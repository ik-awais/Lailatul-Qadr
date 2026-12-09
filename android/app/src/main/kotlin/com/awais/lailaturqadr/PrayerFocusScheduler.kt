package com.awais.lailaturqadr

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build

internal object PrayerFocusScheduler {
    const val ACTION_ENABLE = "com.awais.lailaturqadr.PRAYER_FOCUS_ON"
    const val ACTION_DISABLE = "com.awais.lailaturqadr.PRAYER_FOCUS_OFF"
    const val EXTRA_ID = "schedule_id"

    private const val PREFS = "prayer_focus_schedule"
    private const val KEY_ENTRIES = "entries"

    private data class Entry(val action: String, val id: Int, val at: Long)

    @Synchronized
    fun schedule(context: Context, id: Int, atMillis: Long) =
        scheduleAction(context, id, atMillis, ACTION_ENABLE)

    @Synchronized
    fun scheduleDeactivation(context: Context, id: Int, atMillis: Long) =
        scheduleAction(context, id, atMillis, ACTION_DISABLE)

    private fun scheduleAction(
        context: Context,
        id: Int,
        atMillis: Long,
        action: String
    ) {
        val app = context.applicationContext
        val manager = alarmManager(app)
        val trigger = maxOf(atMillis, System.currentTimeMillis() + 1_000L)

        scheduleAlarm(manager, pendingIntent(app, id, action), trigger)

        val entries = readEntries(app)
        entries.removeAll { it.id == id && it.action == action }
        entries.add(Entry(action, id, atMillis))
        saveEntries(app, entries)
    }

    @Synchronized
    fun cancel(context: Context, id: Int) {
        val app = context.applicationContext
        val entries = readEntries(app)
        entries.filter { it.id == id }.forEach {
            alarmManager(app).cancel(pendingIntent(app, id, it.action))
        }
        alarmManager(app).cancel(pendingIntent(app, id, ACTION_ENABLE))
        alarmManager(app).cancel(pendingIntent(app, id, ACTION_DISABLE))
        entries.removeAll { it.id == id }
        saveEntries(app, entries)
    }

    @Synchronized
    fun cancelAll(context: Context) {
        val app = context.applicationContext
        readEntries(app).forEach {
            alarmManager(app).cancel(pendingIntent(app, it.id, it.action))
        }
        saveEntries(app, mutableSetOf())
        PrayerFocusController.deactivate(app)
    }

    @Synchronized
    fun restore(context: Context) {
        val app = context.applicationContext
        val now = System.currentTimeMillis()
        val entries = readEntries(app)
        val remaining = mutableSetOf<Entry>()

        entries.forEach { entry ->
            if (entry.at > now) {
                scheduleAlarm(
                    alarmManager(app),
                    pendingIntent(app, entry.id, entry.action),
                    entry.at
                )
                remaining.add(entry)
            } else if (entry.action == ACTION_DISABLE) {
                // A missed safety cutoff must release DND after reboot.
                PrayerFocusController.deactivate(app)
            }
        }
        saveEntries(app, remaining)
    }

    @Synchronized
    fun removeFired(context: Context, id: Int, action: String) {
        val app = context.applicationContext
        val entries = readEntries(app)
        entries.removeAll { it.id == id && it.action == action }
        saveEntries(app, entries)
    }

    private fun readEntries(context: Context): MutableSet<Entry> {
        val stored = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getStringSet(KEY_ENTRIES, emptySet()) ?: emptySet()

        return stored.mapNotNull { value ->
            val parts = value.split("|")
            when (parts.size) {
                // Migrate entries saved by the earlier activation-only version.
                2 -> {
                    val id = parts[0].toIntOrNull()
                    val at = parts[1].toLongOrNull()
                    if (id != null && at != null) Entry(ACTION_ENABLE, id, at)
                    else null
                }
                3 -> {
                    val action = parts[0]
                    val id = parts[1].toIntOrNull()
                    val at = parts[2].toLongOrNull()
                    if (
                        (action == ACTION_ENABLE || action == ACTION_DISABLE) &&
                        id != null && at != null
                    ) Entry(action, id, at) else null
                }
                else -> null
            }
        }.toMutableSet()
    }

    private fun saveEntries(context: Context, entries: Set<Entry>) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putStringSet(
                KEY_ENTRIES,
                entries.map { "${it.action}|${it.id}|${it.at}" }.toSet()
            )
            .apply()
    }

    private fun alarmManager(context: Context) =
        context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

    private fun pendingIntent(
        context: Context,
        id: Int,
        action: String
    ): PendingIntent {
        val intent = Intent(context, PrayerFocusAlarmReceiver::class.java).apply {
            this.action = action
            putExtra(EXTRA_ID, id)
        }
        var flags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= 23) flags = flags or PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(context, id, intent, flags)
    }

    private fun scheduleAlarm(
        manager: AlarmManager,
        pending: PendingIntent,
        trigger: Long
    ) {
        if (Build.VERSION.SDK_INT >= 23) {
            val canUseExact = Build.VERSION.SDK_INT < 31 ||
                manager.canScheduleExactAlarms()
            try {
                if (canUseExact) {
                    manager.setExactAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP, trigger, pending
                    )
                } else {
                    manager.setAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP, trigger, pending
                    )
                }
            } catch (_: SecurityException) {
                manager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP, trigger, pending
                )
            }
        } else {
            manager.setExact(AlarmManager.RTC_WAKEUP, trigger, pending)
        }
    }
}

internal object PrayerFocusController {
    private const val PREFS = "prayer_focus_state"
    private const val KEY_ACTIVE = "active"
    private const val KEY_PREVIOUS_FILTER = "previous_filter"

    fun hasAccess(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < 23) return false
        val manager = context.getSystemService(
            Context.NOTIFICATION_SERVICE
        ) as NotificationManager
        return manager.isNotificationPolicyAccessGranted
    }

    fun activate(context: Context) {
        if (!hasAccess(context)) return

        val manager = context.getSystemService(
            Context.NOTIFICATION_SERVICE
        ) as NotificationManager
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (prefs.getBoolean(KEY_ACTIVE, false)) return

        val previous = manager.currentInterruptionFilter
        try {
            manager.setInterruptionFilter(
                NotificationManager.INTERRUPTION_FILTER_ALARMS
            )
            prefs.edit()
                .putBoolean(KEY_ACTIVE, true)
                .putInt(KEY_PREVIOUS_FILTER, previous)
                .apply()
        } catch (_: SecurityException) {
            // Permission might have been revoked.
        }
    }

    fun deactivate(context: Context) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (!prefs.getBoolean(KEY_ACTIVE, false)) return

        if (!hasAccess(context)) {
            prefs.edit().clear().apply()
            return
        }

        val manager = context.getSystemService(
            Context.NOTIFICATION_SERVICE
        ) as NotificationManager

        try {
            if (Build.VERSION.SDK_INT >= 35) {
                manager.setInterruptionFilter(
                    NotificationManager.INTERRUPTION_FILTER_ALL
                )
            } else if (
                manager.currentInterruptionFilter ==
                NotificationManager.INTERRUPTION_FILTER_ALARMS
            ) {
                manager.setInterruptionFilter(
                    prefs.getInt(
                        KEY_PREVIOUS_FILTER,
                        NotificationManager.INTERRUPTION_FILTER_ALL
                    )
                )
            }
        } catch (_: SecurityException) {
            // Do not override settings if access has been revoked.
        } finally {
            prefs.edit().clear().apply()
        }
    }
}
