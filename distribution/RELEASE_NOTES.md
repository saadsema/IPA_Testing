# Release Notes — Namaz Reminder

- **Application Name:** Namaz Reminder
- **Version:** 1.0.0
- **Build Number:** 1
- **Organization:** MotaTaiwad Youth
- **Support Email:** saadsema41@gmail.com *(For general enquiries, feedback and technical queries.)*
- **Supported Platforms:** Android (API 24+ / Android 7.0+), iOS (iOS 13.0+ — source & Xcode project ready; requires macOS/Xcode signing for IPA)

## Main Features
- **Offline Prayer Time Engine:** Local calculation using `adhan` with 10 calculation methods, Hanafi & Shafi Asr options, and manual minute adjustments.
- **Location & City Search:** Optional GPS detection plus instant offline + online geocoding city/town/district search (supports Indian & international locations such as Valsad, Gujarat, India).
- **Dedicated Fajr Wake-Up Alarm (Android):** Native Kotlin `AlarmManager.setAlarmClock()` engine with lock-screen `AlarmActivity`, snooze, dismiss, and reboot/timezone recovery.
- **Smart Prayer Notifications:** Per-prayer sound, vibration, pre-prayer reminders, and at-prayer-time alerts.
- **Daily Salah Tracker & Calendar:** Independent 5-prayer check-ins, dedicated Fajr checklist, monthly calendar history, and streak statistics.
- **Islamic Reminders:** Bundled offline Quranic verses, authentic Hadith, and motivational reflections with Arabic, English, Roman Urdu, and favourites.
- **Privacy-First Local Storage & JSON Backup:** No login, no cloud backend, no tracking; manual JSON export and validated transactional restore.

## Important Fixes in This Release
- Standardized application branding to **Namaz Reminder** across Flutter, Android, iOS, and distribution metadata.
- Fixed manual city search to support **Valsad, Gujarat, India** and other Indian/international towns and districts via tokenized offline search + OpenStreetMap Nominatim geocoding with offline fallback.
- Added full iOS Xcode project configuration (`Info.plist` location usage description, `AppDelegate.swift` notification delegate, and time-sensitive iOS Fajr notification fallback).

## Known Platform Limitations
- **Android:** On Android 12+, exact alarm delivery depends on user-granted `SCHEDULE_EXACT_ALARM` permission; on Android 14+, lock-screen full-screen alarm presentation depends on `USE_FULL_SCREEN_INTENT` (falls back to a high-priority notification when denied).
- **iOS:** Apple restricts third-party apps from launching full-screen background alarms over the lock screen; Fajr wake-up reminders use time-sensitive local notifications. No `.ipa` is included in this package because macOS/Xcode and Apple Developer signing credentials are required to produce an installable IPA.
