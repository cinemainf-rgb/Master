package com.fazlaka.master.fazlaka_master

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val BATTERY_CHANNEL = "com.fazlaka.master/battery"
    private val SMS_CHANNEL = "com.fazlaka.master/sms_background"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // ═══════ Battery Optimization Channel ═══════
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BATTERY_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isIgnoringBatteryOptimizations" -> {
                    try {
                        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                        result.success(pm.isIgnoringBatteryOptimizations(packageName))
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "requestIgnore" -> {
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                            if (!pm.isIgnoringBatteryOptimizations(packageName)) {
                                val intent = Intent(
                                    Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS
                                )
                                intent.data = Uri.parse("package:$packageName")
                                startActivity(intent)
                            }
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }

        // ═══════ SMS Background Channel ═══════
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SMS_CHANNEL
        ).setMethodCallHandler { call, result ->
            val prefs = getSharedPreferences("fazlaka", Context.MODE_PRIVATE)
            when (call.method) {
                "isEnabled" -> {
                    result.success(prefs.getBoolean("sms_auto_sync", false))
                }
                "setEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    prefs.edit().putBoolean("sms_auto_sync", enabled).apply()
                    result.success(true)
                }
                "getPendingSms" -> {
                    try {
                        val pending = prefs.getStringSet("pending_sms", mutableSetOf())
                            ?: mutableSetOf()
                        val list = pending.map { entry ->
                            val parts = entry.split("|", limit = 3)
                            mapOf(
                                "sender" to (parts.getOrNull(0) ?: ""),
                                "body" to (parts.getOrNull(1) ?: "")
                            )
                        }
                        result.success(list)
                    } catch (e: Exception) {
                        result.success(emptyList<Map<String, String>>())
                    }
                }
                "clearPendingSms" -> {
                    prefs.edit().remove("pending_sms").apply()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
}
