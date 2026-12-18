package com.sakeenah.app

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.sakeenah.app/shield"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasOverlayPermission" -> {
                    result.success(if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) Settings.canDrawOverlays(this) else true)
                }
                "requestOverlayPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(this)) {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName")
                        )
                        startActivity(intent)
                    }
                    result.success(true)
                }
                "startShield" -> {
                    val blurStrength = call.argument<Double>("blurStrength") ?: 20.0
                    val intent = Intent(this, BlurShieldService::class.java).apply {
                        putExtra("blurStrength", blurStrength.toFloat())
                        putExtra("action", "SHOW")
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(intent)
                    } else {
                        startService(intent)
                    }
                    result.success(true)
                }
                "stopShield" -> {
                    val intent = Intent(this, BlurShieldService::class.java)
                    stopService(intent)
                    result.success(true)
                }
                "toggleOverlay" -> {
                    val visible = call.argument<Boolean>("visible") ?: false
                    val intent = Intent(this, BlurShieldService::class.java).apply {
                        putExtra("action", if (visible) "SHOW" else "HIDE")
                    }
                    startService(intent)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
}
