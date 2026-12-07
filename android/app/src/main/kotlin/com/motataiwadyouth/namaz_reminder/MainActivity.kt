package com.motataiwadyouth.namaz_reminder

import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.motataiwadyouth.namaz_reminder/alarm"
        private const val NOTIF_CHANNEL = "com.motataiwadyouth.namaz_reminder/notifications"
    }

    private var notifChannel: MethodChannel? = null
    private var alarmChannel: MethodChannel? = null
    private var initialNotifPayload: Map<String, String>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        applyAlarmLockScreenFlagsIfRinging(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        applyAlarmLockScreenFlagsIfRinging(intent)
        val payload = extractNotifPayload(intent)
        if (payload != null) {
            notifChannel?.invokeMethod("onNotificationTap", payload)
        }
        val alarmPayload = AlarmForegroundService.activePayload
        if (AlarmForegroundService.isRinging && alarmPayload != null) {
            alarmChannel?.invokeMethod("onAlarmRinging", alarmPayload)
        }
    }

    private fun applyAlarmLockScreenFlagsIfRinging(intent: Intent?) {
        val ringing = AlarmForegroundService.isRinging ||
            (intent?.getBooleanExtra(AlarmReceiver.EXTRA_ALARM_RINGING, false) == true)
        if (!ringing) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
            val km = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
            km.requestDismissKeyguard(this, null)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD
            )
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    private fun clearAlarmLockScreenFlags() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(false)
            setTurnScreenOn(false)
        }
        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    private fun extractNotifPayload(intent: Intent?): Map<String, String>? {
        val hadithId = intent?.getStringExtra(PrayerNotificationReceiver.EXTRA_HADITH_ID)
        val prayerKey = intent?.getStringExtra(PrayerNotificationReceiver.EXTRA_PRAYER_KEY) ?: ""
        if (hadithId.isNullOrEmpty()) return null
        return mapOf("hadithId" to hadithId, "prayerKey" to prayerKey)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initialNotifPayload = extractNotifPayload(intent)

        notifChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NOTIF_CHANNEL)
        notifChannel?.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialNotificationPayload" -> {
                        val payload = initialNotifPayload
                        initialNotifPayload = null
                        result.success(payload)
                    }
                    "syncPrayerNotifications" -> {
                        @Suppress("UNCHECKED_CAST")
                        val entries = call.argument<List<Map<String, Any?>>>("entries") ?: emptyList()
                        val res = PrayerNotificationScheduler.syncNotifications(this, entries)
                        result.success(res)
                    }

                    "cancelPrayerNotifications" -> {
                        val ids = call.argument<List<Int>>("ids") ?: emptyList()
                        PrayerNotificationScheduler.cancelIds(this, ids)
                        result.success(true)
                    }

                    "scheduleDelayedTestNotification" -> {
                        val delaySeconds = call.argument<Int>("delaySeconds") ?: 10
                        val mode = PrayerNotificationScheduler.scheduleDelayedTest(this, delaySeconds)
                        result.success(mode)
                    }

                    "openNotificationSettings" -> {
                        val intent = Intent().apply {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                action = Settings.ACTION_APP_NOTIFICATION_SETTINGS
                                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                            } else {
                                action = Settings.ACTION_APPLICATION_DETAILS_SETTINGS
                                data = Uri.parse("package:$packageName")
                            }
                        }
                        startActivity(intent)
                        result.success(true)
                    }

                    "getNotificationDiagnostics" -> {
                        result.success(PrayerNotificationScheduler.getDiagnostics(this))
                    }

                    else -> result.notImplemented()
                }
            }

        alarmChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        alarmChannel?.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getActiveAlarmPayload" -> {
                        result.success(
                            if (AlarmForegroundService.isRinging) AlarmForegroundService.activePayload else null
                        )
                    }

                    "dismissActiveAlarm" -> {
                        sendBroadcast(
                            Intent(this, AlarmReceiver::class.java).apply {
                                action = AlarmReceiver.ACTION_DISMISS
                            }
                        )
                        clearAlarmLockScreenFlags()
                        result.success(true)
                    }

                    "snoozeActiveAlarm" -> {
                        val minutes = call.argument<Int>("snoozeMinutes") ?: 10
                        sendBroadcast(
                            Intent(this, AlarmReceiver::class.java).apply {
                                action = AlarmReceiver.ACTION_SNOOZE
                                putExtra(AlarmReceiver.EXTRA_SNOOZE_MINUTES, minutes)
                            }
                        )
                        clearAlarmLockScreenFlags()
                        result.success(true)
                    }

                    "scheduleFajrAlarm" -> {
                        val triggerAt = (call.argument<Number>("triggerAtMillis"))?.toLong() ?: 0L
                        val nextTriggerAt = (call.argument<Number>("nextTriggerAtMillis"))?.toLong() ?: 0L
                        val fajrTimeText = call.argument<String>("fajrTimeText") ?: ""
                        val nextFajrTimeText = call.argument<String>("nextFajrTimeText") ?: ""
                        val soundKey = call.argument<String>("soundKey") ?: "default_alarm"
                        val vibrate = call.argument<Boolean>("vibrate") ?: true
                        val snoozeMinutes = call.argument<Int>("snoozeMinutes") ?: 10
                        val dismissalMethod = call.argument<String>("dismissalMethod") ?: "normal"
                        val longPressSeconds = call.argument<Int>("longPressSeconds") ?: 5
                        val mathDifficulty = call.argument<String>("mathDifficulty") ?: "easy"
                        val shakeCount = call.argument<Int>("shakeCount") ?: 3

                        val status = AlarmScheduler.saveAndSchedule(
                            context = this,
                            triggerAtMillis = triggerAt,
                            nextTriggerAtMillis = nextTriggerAt,
                            fajrTimeText = fajrTimeText,
                            nextFajrTimeText = nextFajrTimeText,
                            soundKey = soundKey,
                            vibrate = vibrate,
                            snoozeMinutes = snoozeMinutes,
                            dismissalMethod = dismissalMethod,
                            longPressSeconds = longPressSeconds,
                            mathDifficulty = mathDifficulty,
                            shakeCount = shakeCount
                        )
                        result.success(status)
                    }

                    "cancelFajrAlarm" -> {
                        AlarmScheduler.cancelAll(this)
                        result.success(true)
                    }

                    "snoozeFajrAlarm" -> {
                        val minutes = call.argument<Int>("snoozeMinutes") ?: 10
                        val status = AlarmScheduler.scheduleSnooze(this, minutes)
                        result.success(status)
                    }

                    "canScheduleExactAlarms" -> {
                        result.success(AlarmScheduler.canScheduleExactAlarms(this))
                    }

                    "openExactAlarmSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                                data = Uri.parse("package:$packageName")
                            }
                            startActivity(intent)
                        }
                        result.success(true)
                    }

                    "canUseFullScreenIntent" -> {
                        result.success(AlarmScheduler.canUseFullScreenIntent(this))
                    }

                    "openFullScreenIntentSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                            val intent = Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT).apply {
                                data = Uri.parse("package:$packageName")
                            }
                            startActivity(intent)
                        }
                        result.success(true)
                    }

                    "isIgnoringBatteryOptimizations" -> {
                        result.success(AlarmScheduler.isIgnoringBatteryOptimizations(this))
                    }

                    "openBatteryOptimizationSettings" -> {
                        val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                        startActivity(intent)
                        result.success(true)
                    }

                    "triggerTestAlarm" -> {
                        val fajrTimeText = call.argument<String>("fajrTimeText") ?: "Test Fajr"
                        val soundKey = call.argument<String>("soundKey") ?: "default_alarm"
                        val vibrate = call.argument<Boolean>("vibrate") ?: true
                        val snoozeMinutes = call.argument<Int>("snoozeMinutes") ?: 5
                        val dismissalMethod = call.argument<String>("dismissalMethod") ?: "normal"
                        val longPressSeconds = call.argument<Int>("longPressSeconds") ?: 5
                        val mathDifficulty = call.argument<String>("mathDifficulty") ?: "easy"
                        val shakeCount = call.argument<Int>("shakeCount") ?: 3
                        val triggerAt = System.currentTimeMillis() + 5000L
                        val status = AlarmScheduler.saveAndSchedule(
                            context = this,
                            triggerAtMillis = triggerAt,
                            nextTriggerAtMillis = triggerAt + 86_400_000L,
                            fajrTimeText = fajrTimeText,
                            nextFajrTimeText = fajrTimeText,
                            soundKey = soundKey,
                            vibrate = vibrate,
                            snoozeMinutes = snoozeMinutes,
                            dismissalMethod = dismissalMethod,
                            longPressSeconds = longPressSeconds,
                            mathDifficulty = mathDifficulty,
                            shakeCount = shakeCount
                        )
                        result.success(status)
                    }

                    else -> result.notImplemented()
                }
            }
    }
}
