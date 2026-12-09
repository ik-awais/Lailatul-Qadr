package com.awais.lailaturqadr

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class PrayerFocusAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra(PrayerFocusScheduler.EXTRA_ID, -1)
        if (id < 0) return

        when (intent.action) {
            PrayerFocusScheduler.ACTION_ENABLE -> {
                PrayerFocusScheduler.removeFired(
                    context, id, PrayerFocusScheduler.ACTION_ENABLE
                )
                PrayerFocusController.activate(context)
            }
            PrayerFocusScheduler.ACTION_DISABLE -> {
                PrayerFocusScheduler.removeFired(
                    context, id, PrayerFocusScheduler.ACTION_DISABLE
                )
                PrayerFocusController.deactivate(context)
            }
        }
    }
}

class PrayerFocusBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            "android.intent.action.QUICKBOOT_POWERON",
            "com.htc.intent.action.QUICKBOOT_POWERON" -> {
                PrayerFocusScheduler.restore(context)
            }
        }
    }
}
