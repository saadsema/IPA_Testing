package com.motataiwadyouth.namaz_reminder

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.core.app.NotificationCompat

class AlarmForegroundService : Service() {
    companion object {
        const val CHANNEL_ID = "fajr_alarm_channel"
        const val NOTIFICATION_ID = 9001

        @Volatile
        var isRinging: Boolean = false
            private set

        @Volatile
        var activePayload: Map<String, Any>? = null
            private set
    }

    private var mediaPlayer: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private var wakeLock: PowerManager.WakeLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val fajrTime = intent?.getStringExtra(AlarmReceiver.EXTRA_FAJR_TIME) ?: ""
        val soundKey = intent?.getStringExtra(AlarmReceiver.EXTRA_SOUND_KEY) ?: "default_alarm"
        val vibrate = intent?.getBooleanExtra(AlarmReceiver.EXTRA_VIBRATE, true) ?: true
        val snoozeMinutes = intent?.getIntExtra(AlarmReceiver.EXTRA_SNOOZE_MINUTES, 10) ?: 10
        val dismissalMethod = intent?.getStringExtra(AlarmReceiver.EXTRA_DISMISSAL_METHOD) ?: "normal"
        val longPressSeconds = intent?.getIntExtra(AlarmReceiver.EXTRA_LONG_PRESS_SECONDS, 5) ?: 5
        val mathDifficulty = intent?.getStringExtra(AlarmReceiver.EXTRA_MATH_DIFFICULTY) ?: "easy"
        val shakeCount = intent?.getIntExtra(AlarmReceiver.EXTRA_SHAKE_COUNT, 3) ?: 3

        val useChallenge = dismissalMethod != "normal"

        isRinging = true
        activePayload = if (useChallenge) {
            mapOf(
                "fajrTimeText" to fajrTime,
                "snoozeMinutes" to snoozeMinutes,
                "dismissalMethod" to dismissalMethod,
                "longPressSeconds" to longPressSeconds,
                "mathDifficulty" to mathDifficulty,
                "shakeCount" to shakeCount
            )
        } else {
            null
        }

        acquireWakeLock()
        createChannel()
        val notification = buildNotification(
            fajrTime = fajrTime,
            snoozeMinutes = snoozeMinutes,
            useChallenge = useChallenge,
            dismissalMethod = dismissalMethod,
            longPressSeconds = longPressSeconds,
            mathDifficulty = mathDifficulty,
            shakeCount = shakeCount
        )
        startForeground(NOTIFICATION_ID, notification)

        startAudio(soundKey)
        if (vibrate) startVibration()

        val activityIntent = if (useChallenge) {
            Intent(this, MainActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP
                )
                putExtra(AlarmReceiver.EXTRA_ALARM_RINGING, true)
                putExtra(AlarmReceiver.EXTRA_FAJR_TIME, fajrTime)
                putExtra(AlarmReceiver.EXTRA_SNOOZE_MINUTES, snoozeMinutes)
                putExtra(AlarmReceiver.EXTRA_DISMISSAL_METHOD, dismissalMethod)
                putExtra(AlarmReceiver.EXTRA_LONG_PRESS_SECONDS, longPressSeconds)
                putExtra(AlarmReceiver.EXTRA_MATH_DIFFICULTY, mathDifficulty)
                putExtra(AlarmReceiver.EXTRA_SHAKE_COUNT, shakeCount)
            }
        } else {
            Intent(this, AlarmActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP
                )
                putExtra(AlarmReceiver.EXTRA_FAJR_TIME, fajrTime)
                putExtra(AlarmReceiver.EXTRA_SNOOZE_MINUTES, snoozeMinutes)
            }
        }

        try {
            startActivity(activityIntent)
        } catch (_: Exception) {
            // Notification fullScreenIntent serves as fallback when background launch is restricted
        }

        return START_NOT_STICKY
    }

    override fun onDestroy() {
        isRinging = false
        activePayload = null
        stopAudioAndVibration()
        releaseWakeLock()
        super.onDestroy()
    }

    private fun acquireWakeLock() {
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "NamazReminder::FajrAlarmLock")
        wakeLock?.acquire(5 * 60 * 1000L)
    }

    private fun releaseWakeLock() {
        try {
            if (wakeLock?.isHeld == true) wakeLock?.release()
        } catch (_: Exception) {}
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val existing = nm.getNotificationChannel(CHANNEL_ID)
            if (existing == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "Fajr Wake-Up Alarm",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "High-priority alarm channel for Fajr wake-up"
                    setBypassDnd(true)
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                    setSound(null, null)
                }
                nm.createNotificationChannel(channel)
            }
        }
    }

    private fun buildNotification(
        fajrTime: String,
        snoozeMinutes: Int,
        useChallenge: Boolean,
        dismissalMethod: String,
        longPressSeconds: Int,
        mathDifficulty: String,
        shakeCount: Int
    ): Notification {
        val fullScreenIntent = if (useChallenge) {
            Intent(this, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                putExtra(AlarmReceiver.EXTRA_ALARM_RINGING, true)
                putExtra(AlarmReceiver.EXTRA_FAJR_TIME, fajrTime)
                putExtra(AlarmReceiver.EXTRA_SNOOZE_MINUTES, snoozeMinutes)
                putExtra(AlarmReceiver.EXTRA_DISMISSAL_METHOD, dismissalMethod)
                putExtra(AlarmReceiver.EXTRA_LONG_PRESS_SECONDS, longPressSeconds)
                putExtra(AlarmReceiver.EXTRA_MATH_DIFFICULTY, mathDifficulty)
                putExtra(AlarmReceiver.EXTRA_SHAKE_COUNT, shakeCount)
            }
        } else {
            Intent(this, AlarmActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                putExtra(AlarmReceiver.EXTRA_FAJR_TIME, fajrTime)
                putExtra(AlarmReceiver.EXTRA_SNOOZE_MINUTES, snoozeMinutes)
            }
        }

        val fullScreenPi = PendingIntent.getActivity(
            this,
            AlarmScheduler.REQ_CODE_FULL_SCREEN,
            fullScreenIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val snoozeIntent = Intent(this, AlarmReceiver::class.java).apply {
            action = AlarmReceiver.ACTION_SNOOZE
            putExtra(AlarmReceiver.EXTRA_SNOOZE_MINUTES, snoozeMinutes)
        }
        val snoozePi = PendingIntent.getBroadcast(
            this,
            2002,
            snoozeIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val subtitle = if (fajrTime.isNotEmpty()) {
            "Fajr is at $fajrTime — Wake up for Salah"
        } else {
            "Wake up for Fajr Salah"
        }

        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_namaz)
            .setColor(0xFF101F21.toInt())
            .setContentTitle("Fajr Wake-Up Alarm")
            .setContentText(subtitle)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setFullScreenIntent(fullScreenPi, true)
            .setContentIntent(fullScreenPi)
            .addAction(0, "Snooze ($snoozeMinutes min)", snoozePi)

        if (!useChallenge) {
            val dismissIntent = Intent(this, AlarmReceiver::class.java).apply {
                action = AlarmReceiver.ACTION_DISMISS
            }
            val dismissPi = PendingIntent.getBroadcast(
                this,
                2001,
                dismissIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            builder.addAction(0, "Dismiss", dismissPi)
        }

        return builder.build()
    }

    private fun startAudio(soundKey: String) {
        try {
            val type = when (soundKey) {
                "gentle_chime" -> RingtoneManager.TYPE_NOTIFICATION
                else -> RingtoneManager.TYPE_ALARM
            }
            val uri = RingtoneManager.getDefaultUri(type)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)

            if (uri != null) {
                mediaPlayer = MediaPlayer().apply {
                    setDataSource(applicationContext, uri)
                    setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ALARM)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                    isLooping = true
                    prepare()
                    start()
                }
            }
        } catch (_: Exception) {}
    }

    private fun startVibration() {
        try {
            vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                vm.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }

            val pattern = longArrayOf(0, 800, 600)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator?.vibrate(VibrationEffect.createWaveform(pattern, 0))
            } else {
                @Suppress("DEPRECATION")
                vibrator?.vibrate(pattern, 0)
            }
        } catch (_: Exception) {}
    }

    private fun stopAudioAndVibration() {
        try {
            mediaPlayer?.stop()
            mediaPlayer?.release()
        } catch (_: Exception) {}
        mediaPlayer = null

        try {
            vibrator?.cancel()
        } catch (_: Exception) {}
        vibrator = null
    }
}
