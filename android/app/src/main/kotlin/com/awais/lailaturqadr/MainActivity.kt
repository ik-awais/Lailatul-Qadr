package com.awais.lailaturqadr

import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import android.app.NotificationManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.awais.lailaturqadr/prayer_focus"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isDndAccessGranted" -> {
                    result.success(PrayerFocusController.hasAccess(this))
                }

                "requestDndAccess" -> {
                    if (
                        Build.VERSION.SDK_INT >= 23 &&
                        !PrayerFocusController.hasAccess(this)
                    ) {
                        startActivity(
                            Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
                        )
                    }
                    result.success(null)
                }

                "scheduleFocusAlarm" -> {
                    val id = call.argument<Number>("id")?.toInt()
                    val at = call.argument<Number>("atMillis")?.toLong()
                    if (id == null || at == null) {
                        result.error("INVALID_ARGS", "Missing alarm id or time", null)
                    } else {
                        PrayerFocusScheduler.schedule(this, id, at)
                        result.success(null)
                    }
                }

                "scheduleFocusEnd" -> {
                    val id = call.argument<Number>("id")?.toInt()
                    val at = call.argument<Number>("atMillis")?.toLong()
                    if (id == null || at == null) {
                        result.error("INVALID_ARGS", "Missing alarm id or time", null)
                    } else {
                        PrayerFocusScheduler.scheduleDeactivation(this, id, at)
                        result.success(null)
                    }
                }

                "cancelFocusAlarm" -> {
                    val id = call.argument<Number>("id")?.toInt()
                    if (id == null) {
                        result.error("INVALID_ARGS", "Missing alarm id", null)
                    } else {
                        PrayerFocusScheduler.cancel(this, id)
                        result.success(null)
                    }
                }

                "cancelAllFocusAlarms" -> {
                    PrayerFocusScheduler.cancelAll(this)
                    result.success(null)
                }

                "deactivatePrayerFocus" -> {
                    PrayerFocusController.deactivate(this)
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }
    }
}
