package com.localytics.flutter.localytics_flutter_tester

import io.flutter.app.FlutterApplication
import com.localytics.androidx.Localytics


class MainApplication : FlutterApplication() {
    override fun onCreate() {
        super.onCreate()
        Localytics.Builder()
            .setLoggingEnabled(true)
            .autoIntegrate(this)
    }
}
