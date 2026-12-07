# Namaz Reminder

**Developed by MotaTaiwad Youth**  
Developer Contact: [saadsema41@gmail.com](mailto:saadsema41@gmail.com) *(For general enquiries, feedback and technical queries.)*

## Project Overview
Namaz Reminder is a lightweight, privacy-first, offline-first Islamic prayer reminder and Salah consistency application for Android and iOS. It calculates daily prayer timings locally on the device, provides per-prayer notifications, features a dedicated native Android Fajr wake-up alarm engine (with time-sensitive local notification support on iOS), and helps users track their daily Salah without accounts, logins, or cloud tracking.

## Technology Stack
- **Frontend:** Flutter (3.41.7) + Dart (3.11.5)
- **State Management:** Riverpod (`flutter_riverpod`)
- **Native Android:** Kotlin (`AlarmManager`, `BroadcastReceiver`, `ForegroundService`, `AlarmActivity`)
- **Local Database:** SQLite (`sqflite`)
- **Preferences:** `shared_preferences`
- **Prayer Calculation:** `adhan` (offline astronomical calculation)
- **Location:** `geolocator` + bundled offline city database (`assets/data/cities.json`)
- **Notifications:** `flutter_local_notifications` + `timezone` + `flutter_timezone`
- **Backup & Sharing:** JSON export/import via `file_picker` & `share_plus`

## Architecture
```
lib/
├── app/            # AppConfig, MainShell, Light/Dark themes
├── core/           # Riverpod providers & AppController
├── database/       # AppDatabase (SQLite schema/migrations) & AppRepository
├── models/         # Immutable data models
├── services/       # PrayerTimeService, LocationService, AlarmService, NotificationService, StatisticsService, BackupService
├── features/       # Onboarding, Home, Salah Tracker, Calendar, Progress, Reminders, Fajr Alarm, Settings, Profile, About
└── shared/         # Reusable logo & card widgets
```

## Setup & Build Instructions
1. Ensure Flutter SDK (3.41+) and Android SDK are installed.
2. Fetch dependencies:
   ```bash
   flutter pub get
   ```
3. Run static analysis and tests:
   ```bash
   flutter analyze
   flutter test
   ```
4. Build Android artifacts:
   ```bash
   flutter build apk --debug
   flutter build apk --release
   flutter build appbundle --release
   ```

## Permissions
- **Location (`ACCESS_COARSE_LOCATION` / `ACCESS_FINE_LOCATION`):** Optional; requested only when the user taps "Use Device Location". Manual city selection works completely without location permission.
- **Notifications (`POST_NOTIFICATIONS`):** Required on Android 13+ for prayer reminders and alarm fallback notifications.
- **Exact Alarms (`SCHEDULE_EXACT_ALARM`):** Used on Android 12+ for `AlarmManager.setAlarmClock()` to wake the device at the exact Fajr alarm minute.
- **Full-Screen Intent (`USE_FULL_SCREEN_INTENT`):** Used on Android 14+ to display the distraction-free `AlarmActivity` over the lock screen.

## Android Alarm Limitations
- On Android 12+, if exact alarm permission is denied, the app falls back to inexact alarms and warns the user that exact delivery cannot be guaranteed.
- On Android 14+, if full-screen intent permission is denied, the app presents a high-priority alarm notification with Snooze and Dismiss actions instead.
- Some OEMs (Xiaomi, Samsung, Oppo, Vivo) apply aggressive battery optimizations; users are guided to exempt the app in battery settings.

## Backup & Restore
- Export generates a versioned JSON file containing local profile, prayer/alarm/notification preferences, daily prayer records, Fajr checklists, and favourite reminders.
- Restore validates JSON structure and `schemaVersion`, previews the contents for confirmation, writes inside a SQLite transaction, and recalculates/reschedules active alarms and notifications for the current device timezone.
