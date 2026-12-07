# Namaz Reminder — Complete Feature Checklist

Verified against the current Flutter + Android + iOS codebase (`v1.0.0+1`).

## Implemented Features (Android & Shared Flutter)
1. **Splash & First-Time Setup:** Branded `#101F21` splash screen (`Namaz Reminder` / `Developed by MotaTaiwad Youth`), 5-step onboarding (optional name, GPS or manual city selection, calculation method & Madhab, individual permission prompts, Fajr alarm setup).
2. **Home Dashboard:** Personalized greeting, Gregorian & Hijri dates, quick city selector, live Next Prayer & Fajr countdown, Fajr Alarm status card, Today's Salah progress, 5-prayer timetable with Current/Next/Completed/Pending badges, and Daily Islamic Reminder.
3. **Prayer Time Engine & Location:** Offline calculation via `adhan` (10 calculation methods, Hanafi/Shafi Asr, -30 to +30 min manual offsets), GPS acquisition, and tokenized offline + Nominatim online city search (supports Valsad, Gujarat, India and global cities).
4. **Fajr Wake-Up Alarm:** Native Android `AlarmManager.setAlarmClock()` engine with presets (60, 45, 30, 15 min before Fajr), **Exact Fajr Time** (default), **Manual Fajr Alarm** (validated between Fajr start and before Sunrise), custom tone, vibration, snooze (5/10/15 min), lock-screen `AlarmActivity`, and `BootReceiver` reboot recovery.
5. **Alarm Dismissal Tasks:** Selectable **Dismiss Alarm With** options: **Normal Dismiss** (default), **Long Press Challenge** (3/5/7/10/15s), **Tap Challenge** (5 targets), **Swipe Challenge** (5 right swipes), **Quick Math** (Easy/Medium), **Shake Challenge** (3/5 shakes with sensor fallback), plus 2-step **Emergency Dismiss**.
6. **Prayer Notifications:** Independent ON/OFF, at-prayer-time, pre-prayer reminder (0/5/10/15/30 min), sound, and vibration per prayer; Android `AlarmManager.setExactAndAllowWhileIdle()` delivery with expanded `BigTextStyle` rotated Sahih Hadith & reference; tap-to-open `HadithDetailScreen`; real **Notification Status**, **Test Notification**, **Test Background (10s)**, and **Check Notification Setup** diagnostics.
7. **My Salah Tracker:** Independent 5-prayer completion check-ins with timestamps, historical date editing (future dates blocked), and dedicated Fajr checklist (Woke up, Wudu completed, Mosque attended, Salah completed).
8. **Progress & Statistics:** 7-day rhythm bar chart, current & longest streaks, total completed prayers, Fajr count, weekly & monthly progress, overall completion percentage.
9. **Calendar & History:** Monthly calendar grid with All 5 / Partial / Untracked indicators and editable historical day details.
10. **Hadith & Islamic Reminders:** Bundled offline Quranic verses, Sahih Hadith, and motivational reflections with Arabic (`Amiri` RTL), English, toggleable Roman Urdu, narrator/reference, favourites bookmarking, and text sharing.
11. **Settings, Profile & Backup:** Light / Dark / System themes, optional local profile, JSON backup export & validated transactional restore, Clear History, Reset Application, and About (`Developed by MotaTaiwad Youth`, `saadsema41@gmail.com`).

## Platform Limitations (Honest Disclosure)
- **iOS:** Standard iOS local notifications cannot launch a third-party full-screen alarm over the lock screen from the background or block native notification dismissal; Fajr wake-up reminders use time-sensitive local notifications, and tapping them opens the selected Dismissal Challenge inside the app. iOS footage is not recorded in this Windows environment (Android real-device footage is used).
- **Android OEM Restrictions:** Force-stopping the app or strict OEM battery savers can delay background alarms/notifications until the app is reopened.
