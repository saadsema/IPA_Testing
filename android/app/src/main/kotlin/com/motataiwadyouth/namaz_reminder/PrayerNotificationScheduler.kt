package com.motataiwadyouth.namaz_reminder

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.RingtoneManager
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationManagerCompat
import org.json.JSONArray
import org.json.JSONObject

object PrayerNotificationScheduler {
    private const val TAG = "PrayerNotifScheduler"
    private const val PREFS_NAME = "namaz_prayer_notif_prefs"
    private const val KEY_ENTRIES = "scheduled_entries"

    const val CHANNEL_SOUND_VIBRATE = "daily_prayer_sound_vibrate"
    const val CHANNEL_SOUND_ONLY = "daily_prayer_sound_only"
    const val CHANNEL_VIBRATE_ONLY = "daily_prayer_vibrate_only"
    const val CHANNEL_SILENT = "daily_prayer_silent"

    fun ensureChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val defaultSound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)

        fun createOrKeep(id: String, name: String, sound: Boolean, vibrate: Boolean) {
            if (nm.getNotificationChannel(id) != null) return
            val ch = NotificationChannel(id, name, NotificationManager.IMPORTANCE_HIGH).apply {
                description = "Daily Salah time notifications"
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                enableVibration(vibrate)
                if (sound) {
                    setSound(defaultSound, Notification.AUDIO_ATTRIBUTES_DEFAULT)
                } else {
                    setSound(null, null)
                }
            }
            nm.createNotificationChannel(ch)
        }

        createOrKeep(CHANNEL_SOUND_VIBRATE, "Daily Prayer Notifications", true, true)
        createOrKeep(CHANNEL_SOUND_ONLY, "Daily Prayer Notifications (No Vibrate)", true, false)
        createOrKeep(CHANNEL_VIBRATE_ONLY, "Daily Prayer Notifications (Vibrate Only)", false, true)
        createOrKeep(CHANNEL_SILENT, "Daily Prayer Notifications (Silent)", false, false)
    }

    fun channelIdFor(sound: Boolean, vibrate: Boolean): String {
        return when {
            sound && vibrate -> CHANNEL_SOUND_VIBRATE
            sound && !vibrate -> CHANNEL_SOUND_ONLY
            !sound && vibrate -> CHANNEL_VIBRATE_ONLY
            else -> CHANNEL_SILENT
        }
    }

    fun areNotificationsEnabled(context: Context): Boolean {
        return NotificationManagerCompat.from(context).areNotificationsEnabled()
    }

    fun syncNotifications(
        context: Context,
        entries: List<Map<String, Any?>>
    ): Map<String, Any> {
        ensureChannels(context)

        // Cancel all previously stored prayer notification IDs (never touches Fajr Alarm IDs 1001..1003)
        val prevArray = loadStoredArray(context)
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (i in 0 until prevArray.length()) {
            val obj = prevArray.optJSONObject(i) ?: continue
            val id = obj.optInt("id", -1)
            if (id > 0) {
                cancelPendingIntent(context, am, id)
            }
        }

        val now = System.currentTimeMillis()
        val exactPermitted = AlarmScheduler.canScheduleExactAlarms(context)
        val notifEnabled = areNotificationsEnabled(context)
        val newArray = JSONArray()
        var scheduledCount = 0

        for (entry in entries) {
            val id = (entry["id"] as? Number)?.toInt() ?: continue
            val triggerAt = (entry["triggerAtMillis"] as? Number)?.toLong() ?: continue
            if (triggerAt <= now) continue

            val title = entry["title"] as? String ?: "Prayer Time"
            val body = entry["body"] as? String ?: "It is time for Salah."
            val expandedText = entry["expandedText"] as? String ?: body
            val reference = entry["reference"] as? String ?: ""
            val hadithId = entry["hadithId"] as? String ?: ""
            val sound = entry["sound"] as? Boolean ?: true
            val vibrate = entry["vibrate"] as? Boolean ?: true
            val prayerKey = entry["prayerKey"] as? String ?: "prayer"

            val obj = JSONObject().apply {
                put("id", id)
                put("triggerAtMillis", triggerAt)
                put("title", title)
                put("body", body)
                put("expandedText", expandedText)
                put("reference", reference)
                put("hadithId", hadithId)
                put("sound", sound)
                put("vibrate", vibrate)
                put("prayerKey", prayerKey)
            }
            newArray.put(obj)

            scheduleSingle(
                context = context,
                am = am,
                id = id,
                triggerAtMillis = triggerAt,
                title = title,
                body = body,
                expandedText = expandedText,
                reference = reference,
                hadithId = hadithId,
                prayerKey = prayerKey,
                sound = sound,
                vibrate = vibrate,
                exactPermitted = exactPermitted
            )
            scheduledCount++
        }

        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_ENTRIES, newArray.toString())
            .apply()

        Log.d(
            TAG,
            "Synced $scheduledCount prayer notifications (exact=$exactPermitted, notifEnabled=$notifEnabled)"
        )

        return mapOf(
            "scheduledCount" to scheduledCount,
            "exactAlarms" to exactPermitted,
            "notificationsEnabled" to notifEnabled,
            "mode" to if (exactPermitted) "exact" else "inexact"
        )
    }

    fun cancelIds(context: Context, ids: List<Int>) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val idSet = ids.toSet()
        for (id in idSet) {
            cancelPendingIntent(context, am, id)
        }
        val prevArray = loadStoredArray(context)
        val filtered = JSONArray()
        for (i in 0 until prevArray.length()) {
            val obj = prevArray.optJSONObject(i) ?: continue
            if (!idSet.contains(obj.optInt("id", -1))) {
                filtered.put(obj)
            }
        }
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_ENTRIES, filtered.toString())
            .apply()
    }

    fun scheduleDelayedTest(context: Context, delaySeconds: Int): String {
        ensureChannels(context)
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val exactPermitted = AlarmScheduler.canScheduleExactAlarms(context)
        val triggerAt = System.currentTimeMillis() + (delaySeconds * 1000L)
        scheduleSingle(
            context = context,
            am = am,
            id = 9901,
            triggerAtMillis = triggerAt,
            title = "Fajr Salah Time — Background Test",
            body = "Time for Fajr Salah. Begin your day with the remembrance of Allah.",
            expandedText = "Hadith of the Day\n\nWhoever prays the morning prayer (Fajr) is under the protection of Allah.\n\n— Sahih Muslim 657",
            reference = "Sahih Muslim 657",
            hadithId = "fajr_muslim_657",
            prayerKey = "fajr",
            sound = true,
            vibrate = true,
            exactPermitted = exactPermitted
        )
        return if (exactPermitted) "exact" else "inexact"
    }

    fun rescheduleFromPrefs(context: Context) {
        ensureChannels(context)
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val exactPermitted = AlarmScheduler.canScheduleExactAlarms(context)
        val arr = loadStoredArray(context)
        val now = System.currentTimeMillis()
        var restored = 0

        for (i in 0 until arr.length()) {
            val obj = arr.optJSONObject(i) ?: continue
            val id = obj.optInt("id", -1)
            val triggerAt = obj.optLong("triggerAtMillis", 0L)
            if (id <= 0 || triggerAt <= now) continue

            scheduleSingle(
                context = context,
                am = am,
                id = id,
                triggerAtMillis = triggerAt,
                title = obj.optString("title", "Prayer Time"),
                body = obj.optString("body", "It is time for Salah."),
                expandedText = obj.optString("expandedText", obj.optString("body", "It is time for Salah.")),
                reference = obj.optString("reference", ""),
                hadithId = obj.optString("hadithId", ""),
                prayerKey = obj.optString("prayerKey", "fajr"),
                sound = obj.optBoolean("sound", true),
                vibrate = obj.optBoolean("vibrate", true),
                exactPermitted = exactPermitted
            )
            restored++
        }
        Log.d(TAG, "Boot/Time recovery restored $restored prayer notifications")
    }

    fun getDiagnostics(context: Context): Map<String, Any> {
        ensureChannels(context)
        val arr = loadStoredArray(context)
        val now = System.currentTimeMillis()
        val upcoming = mutableListOf<Map<String, Any>>()
        for (i in 0 until arr.length()) {
            val obj = arr.optJSONObject(i) ?: continue
            val triggerAt = obj.optLong("triggerAtMillis", 0L)
            if (triggerAt > now) {
                upcoming.add(
                    mapOf(
                        "id" to obj.optInt("id"),
                        "prayerKey" to obj.optString("prayerKey"),
                        "title" to obj.optString("title"),
                        "triggerAtMillis" to triggerAt
                    )
                )
            }
        }
        return mapOf(
            "notificationsEnabled" to areNotificationsEnabled(context),
            "exactAlarms" to AlarmScheduler.canScheduleExactAlarms(context),
            "upcomingCount" to upcoming.size,
            "upcoming" to upcoming
        )
    }

    private fun scheduleSingle(
        context: Context,
        am: AlarmManager,
        id: Int,
        triggerAtMillis: Long,
        title: String,
        body: String,
        expandedText: String,
        reference: String,
        hadithId: String,
        prayerKey: String,
        sound: Boolean,
        vibrate: Boolean,
        exactPermitted: Boolean
    ) {
        val intent = Intent(context, PrayerNotificationReceiver::class.java).apply {
            action = PrayerNotificationReceiver.ACTION_SHOW_PRAYER_NOTIFICATION
            putExtra(PrayerNotificationReceiver.EXTRA_ID, id)
            putExtra(PrayerNotificationReceiver.EXTRA_TITLE, title)
            putExtra(PrayerNotificationReceiver.EXTRA_BODY, body)
            putExtra(PrayerNotificationReceiver.EXTRA_EXPANDED_TEXT, expandedText)
            putExtra(PrayerNotificationReceiver.EXTRA_REFERENCE, reference)
            putExtra(PrayerNotificationReceiver.EXTRA_HADITH_ID, hadithId)
            putExtra(PrayerNotificationReceiver.EXTRA_PRAYER_KEY, prayerKey)
            putExtra(PrayerNotificationReceiver.EXTRA_SOUND, sound)
            putExtra(PrayerNotificationReceiver.EXTRA_VIBRATE, vibrate)
        }
        val pi = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        if (exactPermitted) {
            am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
        } else {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
        }
    }

    private fun cancelPendingIntent(context: Context, am: AlarmManager, id: Int) {
        val intent = Intent(context, PrayerNotificationReceiver::class.java).apply {
            action = PrayerNotificationReceiver.ACTION_SHOW_PRAYER_NOTIFICATION
        }
        val pi = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        am.cancel(pi)
        pi.cancel()
    }

    private fun loadStoredArray(context: Context): JSONArray {
        val raw = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(KEY_ENTRIES, "[]") ?: "[]"
        return try {
            JSONArray(raw)
        } catch (_: Exception) {
            JSONArray()
        }
    }
}
