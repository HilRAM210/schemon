package com.schemon.app

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/// Aktivitas utama: meneruskan tautan `schemon://entry/<id>` ke Dart lewat
/// MethodChannel `schemon/deeplink` (awal peluncuran dan saat app berjalan).
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var initialLink: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) {
            initialLink = intent?.dataString
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "schemon/deeplink")
        channel = ch
        ch.setMethodCallHandler { call, result ->
            if (call.method == "getInitialLink") {
                val link = initialLink
                initialLink = null
                result.success(link)
            } else {
                result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val link = intent.dataString
        if (!link.isNullOrEmpty()) {
            channel?.invokeMethod("onLink", link)
        }
    }
}
