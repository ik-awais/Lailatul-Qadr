package com.awais.lailaturqadr

import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import android.view.View
import android.view.WindowInsets
import android.view.WindowManager
import android.app.NotificationManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.awais.lailaturqadr/prayer_focus"

    private var salahModeActive = false

    private fun applySalahWindowMode(active: Boolean) {
        salahModeActive = active

        if (active) {
            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)

            if (Build.VERSION.SDK_INT >= 30) {
                window.insetsController?.let { controller ->
                    controller.hide(
                        WindowInsets.Type.statusBars() or
                            WindowInsets.Type.navigationBars()
                    )
                    controller.systemBarsBehavior =
                        android.view.WindowInsetsController
                            .BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
                }
            } else {
                @Suppress("DEPRECATION")
                window.decorView.systemUiVisibility =
                    View.SYSTEM_UI_FLAG_FULLSCREEN or
                    View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or
                    View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY or
                    View.SYSTEM_UI_FLAG_LAYOUT_STABLE
            }
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)

            if (Build.VERSION.SDK_INT >= 30) {
                window.insetsController?.show(
                    WindowInsets.Type.statusBars() or
                        WindowInsets.Type.navigationBars()
                )
            } else {
                @Suppress("DEPRECATION")
                window.decorView.systemUiVisibility = View.SYSTEM_UI_FLAG_VISIBLE
            }
        }
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus && salahModeActive) applySalahWindowMode(true)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "setSalahModeActive" -> {
                    val active = call.argument<Boolean>("active") ?: false
                    applySalahWindowMode(active)
                    result.success(null)
                }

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
