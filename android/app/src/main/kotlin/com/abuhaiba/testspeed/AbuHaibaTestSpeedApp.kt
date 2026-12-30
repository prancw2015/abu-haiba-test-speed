package com.abuhaiba.testspeed

import android.os.Bundle
import com.google.firebase.FirebaseApp
import com.google.firebase.FirebaseOptions
import com.google.firebase.analytics.FirebaseAnalytics
import com.google.firebase.crashlytics.FirebaseCrashlytics
import io.flutter.app.FlutterApplication

class AbuHaibaTestSpeedApp : FlutterApplication() {
    var analytics: FirebaseAnalytics? = null
        private set

    override fun onCreate() {
        super.onCreate()
        runCatching {
            if (FirebaseOptions.fromResource(this) != null) {
                if (FirebaseApp.getApps(this).isEmpty()) {
                    FirebaseApp.initializeApp(this)
                }
                analytics = FirebaseAnalytics.getInstance(this)
                FirebaseCrashlytics.getInstance().isCrashlyticsCollectionEnabled = true
            }
        }
        runCatching { UpdateCheckJobService.schedule(this) }
    }

    fun logEvent(name: String, params: Map<String, Any?>?) {
        val fa = analytics ?: return
        val bundle = Bundle()
        params?.forEach { (k, v) ->
            when (v) {
                is Int -> bundle.putInt(k, v)
                is Long -> bundle.putLong(k, v)
                is Double -> bundle.putDouble(k, v)
                is Float -> bundle.putDouble(k, v.toDouble())
                is Boolean -> bundle.putString(k, v.toString())
                is String -> bundle.putString(k, v.take(100))
                null -> {}
                else -> bundle.putString(k, v.toString().take(100))
            }
        }
        fa.logEvent(name, bundle)
    }
}
