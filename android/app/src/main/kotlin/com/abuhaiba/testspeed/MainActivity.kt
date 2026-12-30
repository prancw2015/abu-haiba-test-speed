package com.abuhaiba.testspeed

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.NetworkCapabilities
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.net.Inet4Address
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val networkChannelName = "com.abuhaiba.testspeed/device_network"
    private val updaterChannelName = "com.abuhaiba.testspeed/app_updater"
    private val updaterProgressChannelName = "com.abuhaiba.testspeed/app_updater_progress"

    private val bgExecutor = Executors.newCachedThreadPool()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var progressSink: EventChannel.EventSink? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, networkChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getWifiDetails" -> result.success(collectWifiDetails())
                    "getArpTable" -> result.success(readArpTable())
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, updaterProgressChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    progressSink = events
                }

                override fun onCancel(arguments: Any?) {
                    progressSink = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, updaterChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAppVersion" -> {
                        result.success(AppUpdater.getCurrentVersionName(applicationContext))
                    }
                    "checkForUpdate" -> {
                        bgExecutor.execute {
                            try {
                                val currentVer = AppUpdater.getCurrentVersionName(applicationContext)
                                val info = AppUpdater.checkForUpdateSync(currentVer)
                                mainHandler.post {
                                    result.success(info?.toMap())
                                }
                            } catch (e: Exception) {
                                mainHandler.post {
                                    result.error("UPDATE_CHECK_FAILED", e.message, null)
                                }
                            }
                        }
                    }
                    "getCachedApkPath" -> {
                        val raw = call.arguments as? Map<*, *>
                        val infoMap = raw?.entries?.associate { it.key.toString() to it.value } ?: emptyMap()
                        val info = AppUpdateInfo.fromMap(infoMap)
                        val cached = AppUpdater.getCachedVerifiedApk(applicationContext, info)
                        result.success(cached?.absolutePath)
                    }
                    "startDownloadAndInstall" -> {
                        val raw = call.arguments as? Map<*, *>
                        val infoMap = raw?.entries?.associate { it.key.toString() to it.value } ?: emptyMap()
                        val info = AppUpdateInfo.fromMap(infoMap)
                        result.success(true)
                        bgExecutor.execute {
                            try {
                                val (apkFile, installRes) = AppUpdater.downloadAndInstallSync(
                                    applicationContext,
                                    info
                                ) { pct, detail ->
                                    mainHandler.post {
                                        progressSink?.success(
                                            mapOf(
                                                "status" to "downloading",
                                                "progress" to pct.toDouble(),
                                                "detail" to detail
                                            )
                                        )
                                    }
                                }
                                mainHandler.post {
                                    progressSink?.success(
                                        mapOf(
                                            "status" to "ready",
                                            "progress" to 100.0,
                                            "filePath" to apkFile.absolutePath,
                                            "installResult" to installRes.name
                                        )
                                    )
                                }
                            } catch (e: Exception) {
                                mainHandler.post {
                                    progressSink?.success(
                                        mapOf(
                                            "status" to "error",
                                            "error" to (e.message ?: "فشل تنزيل التحديث")
                                        )
                                    )
                                }
                            }
                        }
                    }
                    "cancelDownload" -> {
                        AppUpdater.cancelDownload()
                        result.success(true)
                    }
                    "launchApkInstaller" -> {
                        val path = call.argument<String>("filePath")
                        if (path.isNullOrBlank()) {
                            result.success("FAILED")
                        } else {
                            val res = AppUpdater.launchInstaller(applicationContext, File(path))
                            result.success(res.name)
                        }
                    }
                    "logAnalyticsEvent" -> {
                        val name = call.argument<String>("name")
                        val params = call.argument<Map<String, Any?>>("params")
                        if (!name.isNullOrBlank()) {
                            (application as? AbuHaibaTestSpeedApp)?.logEvent(name, params)
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Suppress("DEPRECATION")
    private fun collectWifiDetails(): Map<String, Any?> {
        val cm = applicationContext.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        val wm = applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager

        val activeNetwork = cm?.activeNetwork
        val caps = if (activeNetwork != null) cm.getNetworkCapabilities(activeNetwork) else null
        val linkProps: LinkProperties? = if (activeNetwork != null) cm.getLinkProperties(activeNetwork) else null

        val connectionType = when {
            caps == null -> "none"
            caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN) -> "vpn"
            caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "wifi"
            caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> "ethernet"
            caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "cellular"
            else -> "unknown"
        }

        val isMetered = cm?.isActiveNetworkMetered ?: (connectionType == "cellular")

        val fineLocationGranted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED

        val nearbyWifiGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.NEARBY_WIFI_DEVICES
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }

        val dnsServers = linkProps?.dnsServers
            ?.mapNotNull { addr -> addr.hostAddress }
            ?.distinct()
            ?: emptyList<String>()

        val localIp = linkProps?.linkAddresses
            ?.map { it.address }
            ?.firstOrNull { it is Inet4Address && !it.isLoopbackAddress }
            ?.hostAddress

        val gatewayIp = linkProps?.routes
            ?.firstOrNull { it.isDefaultRoute && it.gateway is Inet4Address }
            ?.gateway
            ?.hostAddress
            ?: run {
                val dhcp = wm?.dhcpInfo
                if (dhcp != null && dhcp.gateway != 0) intToIp(dhcp.gateway) else null
            }

        val subnetMask = run {
            val dhcp = wm?.dhcpInfo
            if (dhcp != null && dhcp.netmask != 0) intToIp(dhcp.netmask) else "255.255.255.0"
        }

        var wifiInfo: WifiInfo? = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && caps != null) {
            val transport = caps.transportInfo
            if (transport is WifiInfo) {
                wifiInfo = transport
            }
        }
        if (wifiInfo == null && connectionType == "wifi") {
            wifiInfo = wm?.connectionInfo
        }

        var ssid: String? = null
        var bssid: String? = null
        var rssiDbm: Int? = null
        var signalPercent: Int? = null
        var frequencyMhz: Int? = null
        var linkSpeedMbps: Int? = null
        var rxLinkSpeedMbps: Int? = null
        var txLinkSpeedMbps: Int? = null
        var wifiStandard: String? = null

        if (wifiInfo != null && connectionType == "wifi") {
            val rawSsid = wifiInfo.ssid?.replace("\"", "")?.trim()
            if (!rawSsid.isNullOrEmpty() && rawSsid != "<unknown ssid>") {
                ssid = rawSsid
            }
            val rawBssid = wifiInfo.bssid
            if (!rawBssid.isNullOrEmpty() && rawBssid != "02:00:00:00:00:00") {
                bssid = rawBssid
            }

            if (wifiInfo.rssi in -120..-1) {
                rssiDbm = wifiInfo.rssi
                signalPercent = WifiManager.calculateSignalLevel(rssiDbm, 101).coerceIn(0, 100)
            }
            if (wifiInfo.frequency > 0) {
                frequencyMhz = wifiInfo.frequency
            }
            if (wifiInfo.linkSpeed > 0) {
                linkSpeedMbps = wifiInfo.linkSpeed
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                if (wifiInfo.rxLinkSpeedMbps > 0) rxLinkSpeedMbps = wifiInfo.rxLinkSpeedMbps
                if (wifiInfo.txLinkSpeedMbps > 0) txLinkSpeedMbps = wifiInfo.txLinkSpeedMbps
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                wifiStandard = when (wifiInfo.wifiStandard) {
                    4 -> "Wi-Fi 4 (802.11n)"
                    5 -> "Wi-Fi 5 (802.11ac)"
                    6 -> "Wi-Fi 6 (802.11ax)"
                    7 -> "Wi-Fi 6E"
                    8 -> "Wi-Fi 7 (802.11be)"
                    else -> null
                }
            }
        }

        return mapOf(
            "connectionType" to connectionType,
            "ssid" to ssid,
            "bssid" to bssid,
            "rssiDbm" to rssiDbm,
            "signalPercent" to signalPercent,
            "frequencyMhz" to frequencyMhz,
            "band" to bandFromFrequency(frequencyMhz),
            "channel" to channelFromFrequency(frequencyMhz),
            "linkSpeedMbps" to linkSpeedMbps,
            "rxLinkSpeedMbps" to rxLinkSpeedMbps,
            "txLinkSpeedMbps" to txLinkSpeedMbps,
            "wifiStandard" to wifiStandard,
            "localIp" to localIp,
            "gatewayIp" to gatewayIp,
            "subnetMask" to subnetMask,
            "dnsServers" to dnsServers,
            "isMetered" to isMetered,
            "permissionGranted" to (fineLocationGranted || nearbyWifiGranted),
            "platformNote" to null
        )
    }

    private fun readArpTable(): Map<String, String> {
        val entries = mutableMapOf<String, String>()
        try {
            val arpFile = File("/proc/net/arp")
            if (!arpFile.exists() || !arpFile.canRead()) return entries
            arpFile.forEachLine { line ->
                val parts = line.trim().split(Regex("\\s+"))
                if (parts.size >= 4 && parts[0] != "IP" && parts[3] != "00:00:00:00:00:00") {
                    entries[parts[0]] = parts[3].uppercase()
                }
            }
        } catch (_: Exception) {
        }
        return entries
    }

    private fun intToIp(addr: Int): String {
        return "${addr and 0xFF}.${addr shr 8 and 0xFF}.${addr shr 16 and 0xFF}.${addr shr 24 and 0xFF}"
    }

    private fun bandFromFrequency(freqMhz: Int?): String? {
        if (freqMhz == null) return null
        return when {
            freqMhz in 2400..2500 -> "2.4 GHz"
            freqMhz in 5000..5900 -> "5 GHz"
            freqMhz > 5900 -> "6 GHz"
            else -> null
        }
    }

    private fun channelFromFrequency(freqMhz: Int?): Int? {
        if (freqMhz == null) return null
        return when {
            freqMhz == 2484 -> 14
            freqMhz in 2412..2472 -> ((freqMhz - 2412) / 5) + 1
            freqMhz in 5180..5885 -> (freqMhz - 5000) / 5
            else -> null
        }
    }
}
