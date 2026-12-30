import CoreLocation
import Flutter
import Network
import NetworkExtension
import SystemConfiguration.CaptiveNetwork
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let channelName = "com.abuhaiba.testspeed/device_network"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: channelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(FlutterError(code: "DEALLOCATED", message: "AppDelegate unavailable", details: nil))
        return
      }
      switch call.method {
      case "getWifiDetails":
        self.collectWifiDetails(result: result)
      case "getArpTable":
        // iOS restricts raw ARP table access in App Store sandbox; Dart subnet scanner probes hosts via TCP/mDNS.
        result([String: String]())
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func collectWifiDetails(result: @escaping FlutterResult) {
    let ifInfo = readIPv4InterfaceInfo()
    let locationStatus: CLAuthorizationStatus
    if #available(iOS 14.0, *) {
      locationStatus = CLLocationManager().authorizationStatus
    } else {
      locationStatus = CLLocationManager.authorizationStatus()
    }
    let permissionGranted =
      locationStatus == .authorizedWhenInUse || locationStatus == .authorizedAlways

    if #available(iOS 14.0, *) {
      NEHotspotNetwork.fetchCurrent { network in
        var payload: [String: Any?] = [
          "connectionType": ifInfo.isWifi ? "wifi" : "unknown",
          "localIp": ifInfo.localIp,
          "subnetMask": ifInfo.subnetMask,
          "gatewayIp": ifInfo.gatewayGuess,
          "dnsServers": [String](),
          "isMetered": !ifInfo.isWifi,
          "permissionGranted": permissionGranted,
          "platformNote": "iOS restricts raw dBm and ARP tables outside hotspot entitlements; LAN scan uses local socket discovery."
        ]

        if let network = network {
          payload["ssid"] = network.ssid
          payload["bssid"] = network.bssid
          // NEHotspotNetwork.signalStrength is 0.0..1.0 when available
          if network.signalStrength > 0 {
            let pct = Int((network.signalStrength * 100.0).rounded())
            let approxDbm = Int((-100.0 + network.signalStrength * 55.0).rounded())
            payload["signalPercent"] = pct
            payload["rssiDbm"] = approxDbm
          }
        }
        result(payload)
      }
    } else {
      result([
        "connectionType": ifInfo.isWifi ? "wifi" : "unknown",
        "localIp": ifInfo.localIp,
        "subnetMask": ifInfo.subnetMask,
        "gatewayIp": ifInfo.gatewayGuess,
        "dnsServers": [String](),
        "isMetered": !ifInfo.isWifi,
        "permissionGranted": permissionGranted,
        "platformNote": "iOS 13 fallback"
      ])
    }
  }

  private func readIPv4InterfaceInfo() -> (isWifi: Bool, localIp: String?, subnetMask: String?, gatewayGuess: String?) {
    var localIp: String?
    var subnetMask: String?
    var isWifi = false

    var ifaddr: UnsafeMutablePointer<ifaddrs>?
    guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else {
      return (false, nil, nil, nil)
    }
    defer { freeifaddrs(ifaddr) }

    var ptr = firstAddr
    while true {
      let interface = ptr.pointee
      let name = String(cString: interface.ifa_name)
      if let addr = interface.ifa_addr, addr.pointee.sa_family == UInt8(AF_INET) {
        if name == "en0" {
          isWifi = true
          var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
          getnameinfo(addr, socklen_t(addr.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST)
          localIp = String(cString: host)

          if let netmaskAddr = interface.ifa_netmask {
            var mask = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            getnameinfo(netmaskAddr, socklen_t(netmaskAddr.pointee.sa_len), &mask, socklen_t(mask.count), nil, 0, NI_NUMERICHOST)
            subnetMask = String(cString: mask)
          }
          break
        }
      }
      if let next = interface.ifa_next {
        ptr = next
      } else {
        break
      }
    }

    var gatewayGuess: String?
    if let ip = localIp {
      let parts = ip.split(separator: ".")
      if parts.count == 4 {
        gatewayGuess = "\(parts[0]).\(parts[1]).\(parts[2]).1"
      }
    }
    return (isWifi, localIp, subnetMask, gatewayGuess)
  }
}
