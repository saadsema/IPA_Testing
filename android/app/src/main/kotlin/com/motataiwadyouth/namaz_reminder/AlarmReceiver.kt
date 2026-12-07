package com.motataiwadyouth.namaz_reminder

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.content.ContextCompat

class AlarmReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_FIRE_ALARM = "com.motataiwadyouth.namaz_reminder.ACTION_FIRE_ALARM"
        const val ACTION_DISMISS = "com.motataiwadyouth.namaz_reminder.ACTION_DISMISS"
        const val ACTION_SNOOZE = "com.motataiwadyouth.namaz_reminder.ACTION_SNOOZE"

        const val EXTRA_FAJR_TIME = "fajr_time"
        const val EXTRA_SOUND_KEY = "sound_key"
        const val EXTRA_VIBRATE = "vibrate"
        const val EXTRA_SNOOZE_MINUTES = "snooze_minutes"
        const val EXTRA_IS_SNOOZE = "is_snooze"
        const val EXTRA_DISMISSAL_METHOD = "dismissal_method"
        const val EXTRA_LONG_PRESS_SECONDS = "long_press_seconds"
        const val EXTRA_MATH_DIFFICULTY = "math_difficulty"
        const val EXTRA_SHAKE_COUNT = "shake_count"
        const val EXTRA_ALARM_RINGING = "alarm_ringing"
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_FIRE_ALARM -> {
                val fajrTime = intent.getStringExtra(EXTRA_FAJR_TIME) ?: ""
                val soundKey = intent.getStringExtra(EXTRA_SOUND_KEY) ?: "default_alarm"
                val vibrate = intent.getBooleanExtra(EXTRA_VIBRATE, true)
                val snoozeMinutes = intent.getIntExtra(EXTRA_SNOOZE_MINUTES, 10)
                val isSnooze = intent.getBooleanExtra(EXTRA_IS_SNOOZE, false)
                val dismissalMethod = intent.getStringExtra(EXTRA_DISMISSAL_METHOD) ?: "normal"
                val longPressSeconds = intent.getIntExtra(EXTRA_LONG_PRESS_SECONDS, 5)
                val mathDifficulty = intent.getStringExtra(EXTRA_MATH_DIFFICULTY) ?: "easy"
                val shakeCount = intent.getIntExtra(EXTRA_SHAKE_COUNT, 3)

                if (!isSnooze) {
                    AlarmScheduler.scheduleNextDayIfSaved(context)
                }

                val serviceIntent = Intent(context, AlarmForegroundService::class.java).apply {
                    putExtra(EXTRA_FAJR_TIME, fajrTime)
                    putExtra(EXTRA_SOUND_KEY, soundKey)
                    putExtra(EXTRA_VIBRATE, vibrate)
                    putExtra(EXTRA_SNOOZE_MINUTES, snoozeMinutes)
                    putExtra(EXTRA_DISMISSAL_METHOD, dismissalMethod)
                    putExtra(EXTRA_LONG_PRESS_SECONDS, longPressSeconds)
                    putExtra(EXTRA_MATH_DIFFICULTY, mathDifficulty)
                    putExtra(EXTRA_SHAKE_COUNT, shakeCount)
                }
                ContextCompat.startForegroundService(context, serviceIntent)
            }

            ACTION_DISMISS -> {
                context.stopService(Intent(context, AlarmForegroundService::class.java))
                context.sendBroadcast(Intent(AlarmActivity.ACTION_CLOSE_ALARM_UI).setPackage(context.packageName))
            }

            ACTION_SNOOZE -> {
                val snoozeMinutes = intent.getIntExtra(EXTRA_SNOOZE_MINUTES, 10)
                context.stopService(Intent(context, AlarmForegroundService::class.java))
                context.sendBroadcast(Intent(AlarmActivity.ACTION_CLOSE_ALARM_UI).setPackage(context.packageName))
                AlarmScheduler.scheduleSnooze(context, snoozeMinutes)
            }
        }
    }
}
