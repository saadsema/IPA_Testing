package com.motataiwadyouth.namaz_reminder

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.PowerManager

object AlarmScheduler {
    private const val PREFS_NAME = "namaz_alarm_prefs"
    private const val KEY_ENABLED = "enabled"
    private const val KEY_TRIGGER_AT = "trigger_at_millis"
    private const val KEY_NEXT_TRIGGER_AT = "next_trigger_at_millis"
    private const val KEY_FAJR_TIME_TEXT = "fajr_time_text"
    private const val KEY_NEXT_FAJR_TIME_TEXT = "next_fajr_time_text"
    private const val KEY_SOUND_KEY = "sound_key"
    private const val KEY_VIBRATE = "vibrate"
    private const val KEY_SNOOZE_MINUTES = "snooze_minutes"
    private const val KEY_DISMISSAL_METHOD = "dismissal_method"
    private const val KEY_LONG_PRESS_SECONDS = "long_press_seconds"
    private const val KEY_MATH_DIFFICULTY = "math_difficulty"
    private const val KEY_SHAKE_COUNT = "shake_count"

    const val REQ_CODE_MAIN_ALARM = 1001
    const val REQ_CODE_SNOOZE_ALARM = 1002
    const val REQ_CODE_FULL_SCREEN = 1003

    fun canScheduleExactAlarms(context: Context): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            return am.canScheduleExactAlarms()
        }
        return true
    }

    fun canUseFullScreenIntent(context: Context): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            return nm.canUseFullScreenIntent()
        }
        return true
    }

    fun isIgnoringBatteryOptimizations(context: Context): Boolean {
        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        return pm.isIgnoringBatteryOptimizations(context.packageName)
    }

    fun saveAndSchedule(
        context: Context,
        triggerAtMillis: Long,
        nextTriggerAtMillis: Long,
        fajrTimeText: String,
        nextFajrTimeText: String,
        soundKey: String,
        vibrate: Boolean,
        snoozeMinutes: Int,
        dismissalMethod: String = "normal",
        longPressSeconds: Int = 5,
        mathDifficulty: String = "easy",
        shakeCount: Int = 3
    ): String {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit()
            .putBoolean(KEY_ENABLED, true)
            .putLong(KEY_TRIGGER_AT, triggerAtMillis)
            .putLong(KEY_NEXT_TRIGGER_AT, nextTriggerAtMillis)
            .putString(KEY_FAJR_TIME_TEXT, fajrTimeText)
            .putString(KEY_NEXT_FAJR_TIME_TEXT, nextFajrTimeText)
            .putString(KEY_SOUND_KEY, soundKey)
            .putBoolean(KEY_VIBRATE, vibrate)
            .putInt(KEY_SNOOZE_MINUTES, snoozeMinutes)
            .putString(KEY_DISMISSAL_METHOD, dismissalMethod)
            .putInt(KEY_LONG_PRESS_SECONDS, longPressSeconds)
            .putString(KEY_MATH_DIFFICULTY, mathDifficulty)
            .putInt(KEY_SHAKE_COUNT, shakeCount)
            .apply()

        return scheduleInternal(
            context = context,
            triggerAtMillis = triggerAtMillis,
            requestCode = REQ_CODE_MAIN_ALARM,
            fajrTimeText = fajrTimeText,
            soundKey = soundKey,
            vibrate = vibrate,
            snoozeMinutes = snoozeMinutes,
            isSnooze = false,
            dismissalMethod = dismissalMethod,
            longPressSeconds = longPressSeconds,
            mathDifficulty = mathDifficulty,
            shakeCount = shakeCount
        )
    }

    fun scheduleSnooze(context: Context, snoozeMinutes: Int): String {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val fajrTimeText = prefs.getString(KEY_FAJR_TIME_TEXT, "") ?: ""
        val soundKey = prefs.getString(KEY_SOUND_KEY, "default_alarm") ?: "default_alarm"
        val vibrate = prefs.getBoolean(KEY_VIBRATE, true)
        val dismissalMethod = prefs.getString(KEY_DISMISSAL_METHOD, "normal") ?: "normal"
        val longPressSeconds = prefs.getInt(KEY_LONG_PRESS_SECONDS, 5)
        val mathDifficulty = prefs.getString(KEY_MATH_DIFFICULTY, "easy") ?: "easy"
        val shakeCount = prefs.getInt(KEY_SHAKE_COUNT, 3)
        val triggerAt = System.currentTimeMillis() + (snoozeMinutes * 60_000L)

        return scheduleInternal(
            context = context,
            triggerAtMillis = triggerAt,
            requestCode = REQ_CODE_SNOOZE_ALARM,
            fajrTimeText = fajrTimeText,
            soundKey = soundKey,
            vibrate = vibrate,
            snoozeMinutes = snoozeMinutes,
            isSnooze = true,
            dismissalMethod = dismissalMethod,
            longPressSeconds = longPressSeconds,
            mathDifficulty = mathDifficulty,
            shakeCount = shakeCount
        )
    }

    fun scheduleNextDayIfSaved(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        if (!prefs.getBoolean(KEY_ENABLED, false)) return

        val nextTrigger = prefs.getLong(KEY_NEXT_TRIGGER_AT, 0L)
        if (nextTrigger <= System.currentTimeMillis()) return

        val nextFajrText = prefs.getString(KEY_NEXT_FAJR_TIME_TEXT, "") ?: ""
        val soundKey = prefs.getString(KEY_SOUND_KEY, "default_alarm") ?: "default_alarm"
        val vibrate = prefs.getBoolean(KEY_VIBRATE, true)
        val snoozeMinutes = prefs.getInt(KEY_SNOOZE_MINUTES, 10)
        val dismissalMethod = prefs.getString(KEY_DISMISSAL_METHOD, "normal") ?: "normal"
        val longPressSeconds = prefs.getInt(KEY_LONG_PRESS_SECONDS, 5)
        val mathDifficulty = prefs.getString(KEY_MATH_DIFFICULTY, "easy") ?: "easy"
        val shakeCount = prefs.getInt(KEY_SHAKE_COUNT, 3)

        prefs.edit()
            .putLong(KEY_TRIGGER_AT, nextTrigger)
            .putString(KEY_FAJR_TIME_TEXT, nextFajrText)
            .apply()

        scheduleInternal(
            context = context,
            triggerAtMillis = nextTrigger,
            requestCode = REQ_CODE_MAIN_ALARM,
            fajrTimeText = nextFajrText,
            soundKey = soundKey,
            vibrate = vibrate,
            snoozeMinutes = snoozeMinutes,
            isSnooze = false,
            dismissalMethod = dismissalMethod,
            longPressSeconds = longPressSeconds,
            mathDifficulty = mathDifficulty,
            shakeCount = shakeCount
        )
    }

    fun rescheduleFromPrefs(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        if (!prefs.getBoolean(KEY_ENABLED, false)) return

        val now = System.currentTimeMillis()
        var triggerAt = prefs.getLong(KEY_TRIGGER_AT, 0L)
        var fajrText = prefs.getString(KEY_FAJR_TIME_TEXT, "") ?: ""

        if (triggerAt <= now) {
            val nextTrigger = prefs.getLong(KEY_NEXT_TRIGGER_AT, 0L)
            if (nextTrigger > now) {
                triggerAt = nextTrigger
                fajrText = prefs.getString(KEY_NEXT_FAJR_TIME_TEXT, "") ?: ""
            } else {
                return
            }
        }

        val soundKey = prefs.getString(KEY_SOUND_KEY, "default_alarm") ?: "default_alarm"
        val vibrate = prefs.getBoolean(KEY_VIBRATE, true)
        val snoozeMinutes = prefs.getInt(KEY_SNOOZE_MINUTES, 10)
        val dismissalMethod = prefs.getString(KEY_DISMISSAL_METHOD, "normal") ?: "normal"
        val longPressSeconds = prefs.getInt(KEY_LONG_PRESS_SECONDS, 5)
        val mathDifficulty = prefs.getString(KEY_MATH_DIFFICULTY, "easy") ?: "easy"
        val shakeCount = prefs.getInt(KEY_SHAKE_COUNT, 3)

        scheduleInternal(
            context = context,
            triggerAtMillis = triggerAt,
            requestCode = REQ_CODE_MAIN_ALARM,
            fajrTimeText = fajrText,
            soundKey = soundKey,
            vibrate = vibrate,
            snoozeMinutes = snoozeMinutes,
            isSnooze = false,
            dismissalMethod = dismissalMethod,
            longPressSeconds = longPressSeconds,
            mathDifficulty = mathDifficulty,
            shakeCount = shakeCount
        )
    }

    fun cancelAll(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putBoolean(KEY_ENABLED, false).apply()

        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        cancelRequest(context, am, REQ_CODE_MAIN_ALARM)
        cancelRequest(context, am, REQ_CODE_SNOOZE_ALARM)
    }

    private fun cancelRequest(context: Context, am: AlarmManager, requestCode: Int) {
        val intent = Intent(context, AlarmReceiver::class.java).apply {
            action = AlarmReceiver.ACTION_FIRE_ALARM
        }
        val pi = PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        am.cancel(pi)
        pi.cancel()
    }

    private fun scheduleInternal(
        context: Context,
        triggerAtMillis: Long,
        requestCode: Int,
        fajrTimeText: String,
        soundKey: String,
        vibrate: Boolean,
        snoozeMinutes: Int,
        isSnooze: Boolean,
        dismissalMethod: String,
        longPressSeconds: Int,
        mathDifficulty: String,
        shakeCount: Int
    ): String {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, AlarmReceiver::class.java).apply {
            action = AlarmReceiver.ACTION_FIRE_ALARM
            putExtra(AlarmReceiver.EXTRA_FAJR_TIME, fajrTimeText)
            putExtra(AlarmReceiver.EXTRA_SOUND_KEY, soundKey)
            putExtra(AlarmReceiver.EXTRA_VIBRATE, vibrate)
            putExtra(AlarmReceiver.EXTRA_SNOOZE_MINUTES, snoozeMinutes)
            putExtra(AlarmReceiver.EXTRA_IS_SNOOZE, isSnooze)
            putExtra(AlarmReceiver.EXTRA_DISMISSAL_METHOD, dismissalMethod)
            putExtra(AlarmReceiver.EXTRA_LONG_PRESS_SECONDS, longPressSeconds)
            putExtra(AlarmReceiver.EXTRA_MATH_DIFFICULTY, mathDifficulty)
            putExtra(AlarmReceiver.EXTRA_SHAKE_COUNT, shakeCount)
        }

        val pendingIntent = PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val showIntent = PendingIntent.getActivity(
            context,
            REQ_CODE_FULL_SCREEN,
            Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return if (canScheduleExactAlarms(context)) {
            val info = AlarmManager.AlarmClockInfo(triggerAtMillis, showIntent)
            am.setAlarmClock(info, pendingIntent)
            "exact"
        } else {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
            "inexact"
        }
    }
}
