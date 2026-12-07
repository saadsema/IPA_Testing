# iOS Alarms & Notifications Architecture

## 1. Daily 5-Prayer Notifications (`NotificationService`)
- Uses `flutter_local_notifications` (`DarwinInitializationSettings` + `UNUserNotificationCenter`).
- Requests permission at user-initiated onboarding/settings actions (`requestPermission()`).
- Schedules local notifications for `Fajr`, `Dhuhr`, `Asr`, `Maghrib`, and `Isha` using device timezone (`timezone` + `flutter_timezone`) and rotates authentic Hadith reminders.
- Cancels and reschedules cleanly whenever location, calculation method, Madhab, or notification preferences change.

## 2. Fajr Wake-Up Alarm (`AppDelegate.swift` + `AlarmService`)
- **Channel:** `com.motataiwadyouth.namaz_reminder/ios_alarm`
- **Supported Offsets:** Exact Fajr Time (default), 15/30/45/60 minutes before Fajr, and Manual Fajr Alarm (validated from Fajr start until before Sunrise).
- **iOS 15–25 Behavior:** Schedules a `UNCalendarNotificationTrigger` via `UNUserNotificationCenter` with `UNNotificationInterruptionLevel.timeSensitive` and interactive `FAJR_ALARM_CATEGORY` actions (`Snooze`, `Dismiss`).
- **iOS 26+ (`AlarmKit`):** Guarded with `#if canImport(AlarmKit)` and `@available(iOS 26.0, *)` + `NSAlarmKitUsageDescription` in `Info.plist` so Xcode 16/18 builds compile cleanly while Xcode 26+ SDKs can detect `AlarmKit` availability.

## 3. Honest iOS Platform Limitations
- **No Lock-Screen Full-Screen Override (iOS < 26):** Unlike Android `AlarmManager.setAlarmClock()` + `AlarmActivity`, iOS does not allow third-party apps to launch a full-screen dismiss challenge automatically over the lock screen when the app is terminated.
- **Silent / Focus Mode:** Time-sensitive notifications respect system mute/Focus rules unless the user enables Time Sensitive notifications for Namaz Reminder in iOS Settings.
- **Android Protection:** Zero changes were made to Android `AlarmScheduler.kt`, `AlarmActivity.kt`, `BootReceiver.kt`, or `AlarmForegroundService.kt`.
