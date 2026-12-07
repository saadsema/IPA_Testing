package com.motataiwadyouth.namaz_reminder

import android.app.Activity
import android.app.KeyguardManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.view.Gravity
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextClock
import android.widget.TextView

class AlarmActivity : Activity() {
    companion object {
        const val ACTION_CLOSE_ALARM_UI = "com.motataiwadyouth.namaz_reminder.CLOSE_ALARM_UI"
    }

    private val closeReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            finish()
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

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
                    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD
            )
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)

        val fajrTime = intent.getStringExtra(AlarmReceiver.EXTRA_FAJR_TIME) ?: ""
        val snoozeMinutes = intent.getIntExtra(AlarmReceiver.EXTRA_SNOOZE_MINUTES, 10)

        setContentView(buildAlarmLayout(fajrTime, snoozeMinutes))

        val filter = IntentFilter(ACTION_CLOSE_ALARM_UI)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(closeReceiver, filter, RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("UnspecifiedRegisterReceiverFlag")
            registerReceiver(closeReceiver, filter)
        }
    }

    override fun onDestroy() {
        try {
            unregisterReceiver(closeReceiver)
        } catch (_: Exception) {}
        super.onDestroy()
    }

    private fun buildAlarmLayout(fajrTime: String, snoozeMinutes: Int): LinearLayout {
        val bgMidnight = Color.parseColor("#142B32")
        val goldAccent = Color.parseColor("#B99A65")
        val ivoryText = Color.parseColor("#F8F5EE")
        val sageText = Color.parseColor("#A9B7A7")
        val cardBg = Color.parseColor("#1C3B3C")

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setBackgroundColor(bgMidnight)
            setPadding(64, 120, 64, 96)
        }

        val badge = TextView(this).apply {
            text = "FAJR WAKE-UP ALARM"
            textSize = 14f
            letterSpacing = 0.14f
            setTextColor(goldAccent)
            setTypeface(null, Typeface.BOLD)
            gravity = Gravity.CENTER
        }

        val clock = TextClock(this).apply {
            format12Hour = "hh:mm a"
            format24Hour = "HH:mm"
            textSize = 64f
            setTextColor(ivoryText)
            setTypeface(null, Typeface.BOLD)
            gravity = Gravity.CENTER
            setPadding(0, 32, 0, 16)
        }

        val fajrLabel = TextView(this).apply {
            text = if (fajrTime.isNotEmpty()) "Scheduled Fajr: $fajrTime" else "Fajr Prayer Time Approaching"
            textSize = 18f
            setTextColor(goldAccent)
            gravity = Gravity.CENTER
            setPadding(0, 8, 0, 32)
        }

        val message = TextView(this).apply {
            text = "Prayer is better than sleep.\nRise for Wudu and Fajr Salah."
            textSize = 17f
            setTextColor(sageText)
            gravity = Gravity.CENTER
            setLineSpacing(8f, 1.1f)
            setPadding(16, 16, 16, 64)
        }

        val spacer = LinearLayout(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                0,
                1f
            )
        }

        val snoozeBg = GradientDrawable().apply {
            setColor(cardBg)
            cornerRadius = 40f
            setStroke(3, goldAccent)
        }
        val snoozeBtn = Button(this).apply {
            text = "Snooze ($snoozeMinutes min)"
            textSize = 18f
            setTextColor(ivoryText)
            background = snoozeBg
            isAllCaps = false
            setPadding(32, 40, 32, 40)
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply {
                bottomMargin = 28
            }
            setOnClickListener {
                val i = Intent(this@AlarmActivity, AlarmReceiver::class.java).apply {
                    action = AlarmReceiver.ACTION_SNOOZE
                    putExtra(AlarmReceiver.EXTRA_SNOOZE_MINUTES, snoozeMinutes)
                }
                sendBroadcast(i)
                finish()
            }
        }

        val dismissBg = GradientDrawable().apply {
            setColor(goldAccent)
            cornerRadius = 40f
        }
        val dismissBtn = Button(this).apply {
            text = "Dismiss Alarm"
            textSize = 19f
            setTextColor(bgMidnight)
            setTypeface(null, Typeface.BOLD)
            background = dismissBg
            isAllCaps = false
            setPadding(32, 44, 32, 44)
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
            setOnClickListener {
                val i = Intent(this@AlarmActivity, AlarmReceiver::class.java).apply {
                    action = AlarmReceiver.ACTION_DISMISS
                }
                sendBroadcast(i)
                finish()
            }
        }

        root.addView(badge)
        root.addView(clock)
        root.addView(fajrLabel)
        root.addView(message)
        root.addView(spacer)
        root.addView(snoozeBtn)
        root.addView(dismissBtn)
        return root
    }
}
