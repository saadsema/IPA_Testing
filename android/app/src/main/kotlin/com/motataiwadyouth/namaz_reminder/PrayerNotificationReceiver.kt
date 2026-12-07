package com.motataiwadyouth.namaz_reminder

import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import androidx.core.app.NotificationCompat

class PrayerNotificationReceiver : BroadcastReceiver() {
    companion object {
        private const val TAG = "PrayerNotifReceiver"
        const val ACTION_SHOW_PRAYER_NOTIFICATION =
            "com.motataiwadyouth.namaz_reminder.ACTION_SHOW_PRAYER_NOTIFICATION"
        const val EXTRA_ID = "notif_id"
        const val EXTRA_TITLE = "notif_title"
        const val EXTRA_BODY = "notif_body"
        const val EXTRA_EXPANDED_TEXT = "notif_expanded_text"
        const val EXTRA_REFERENCE = "notif_reference"
        const val EXTRA_HADITH_ID = "notif_hadith_id"
        const val EXTRA_PRAYER_KEY = "notif_prayer_key"
        const val EXTRA_SOUND = "notif_sound"
        const val EXTRA_VIBRATE = "notif_vibrate"
    }

    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra(EXTRA_ID, 3000)
        val title = intent.getStringExtra(EXTRA_TITLE) ?: "Prayer Time"
        val body = intent.getStringExtra(EXTRA_BODY) ?: "It is time for Salah."
        val expandedText = intent.getStringExtra(EXTRA_EXPANDED_TEXT) ?: body
        val reference = intent.getStringExtra(EXTRA_REFERENCE) ?: ""
        val hadithId = intent.getStringExtra(EXTRA_HADITH_ID) ?: ""
        val prayerKey = intent.getStringExtra(EXTRA_PRAYER_KEY) ?: ""
        val sound = intent.getBooleanExtra(EXTRA_SOUND, true)
        val vibrate = intent.getBooleanExtra(EXTRA_VIBRATE, true)

        PrayerNotificationScheduler.ensureChannels(context)
        val channelId = PrayerNotificationScheduler.channelIdFor(sound, vibrate)

        val openAppIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
            if (hadithId.isNotEmpty()) {
                putExtra(EXTRA_HADITH_ID, hadithId)
                putExtra(EXTRA_PRAYER_KEY, prayerKey)
            }
        }
        val contentPi = PendingIntent.getActivity(
            context,
            id,
            openAppIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val bigTextStyle = NotificationCompat.BigTextStyle()
            .bigText(expandedText)
            .setBigContentTitle(title)
        if (reference.isNotEmpty()) {
            bigTextStyle.setSummaryText(reference)
        }

        val notification = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.drawable.ic_stat_namaz)
            .setColor(0xFF142B32.toInt())
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(bigTextStyle)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(true)
            .setContentIntent(contentPi)
            .build()

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(id, notification)
        Log.d(TAG, "Delivered prayer notification id=$id channel=$channelId hadith=$hadithId")
    }
}
