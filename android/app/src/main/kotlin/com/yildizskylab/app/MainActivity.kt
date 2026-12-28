package com.yildizskylab.app

import android.content.Intent
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.yildizskylab.app/skypass_wallet"
        ).setMethodCallHandler { call, result ->
            if (call.method == "availableWallets") {
                val wallets = mutableListOf<String>()
                if (isAppEnabled("com.google.android.apps.walletnfcrel")) wallets.add("google")
                if (isAppEnabled("com.samsung.android.spay")) wallets.add("samsung")
                result.success(wallets)
            } else {
                result.notImplemented()
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun isAppEnabled(packageName: String): Boolean = try {
        packageManager.getApplicationInfo(packageName, 0).enabled
    } catch (_: PackageManager.NameNotFoundException) {
        false
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
    }
}
