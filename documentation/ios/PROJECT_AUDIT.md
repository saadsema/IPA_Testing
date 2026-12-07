# Namaz Reminder — Complete iOS & Android Protection Project Audit

**Date:** 2026-12-07  
**Project Root:** `c:\projects\namazReminderApp`  
**Organization:** MotaTaiwad Youth  
**Support Email:** `saadsema41@gmail.com`

---

## 1. Existing Architecture

- **Framework:** Flutter `3.41.7` / Dart `3.11.5` (Material 3, Riverpod `flutter_riverpod: ^2.6.1`).
- **Offline-First Storage:** SQLite via `sqflite` (`AppDatabase` + `AppRepository`, schema v3 in `app_database_io.dart`) plus `SharedPreferences` for onboarding/theme preferences. (Web PWA uses IndexedDB via `app_repository_web.dart`.)
- **Prayer Engine:** Local astronomical calculation via `adhan: ^2.0.0+1`, `hijri: ^3.0.1`, `timezone: ^0.11.2`, `flutter_timezone: ^5.1.1`.
- **Islamic Content:** Bundled offline dataset (`assets/data/reminders.json` & Hadith service) with Arabic, English, Roman Urdu, references, and favourites.
- **Backup & Restore:** Versioned JSON export (`share_plus`, `path_provider`) and validated transactional restore (`file_picker`).

---

## 2. Existing Android Implementation (Protected — Must Remain 100% Unchanged)

- **Package / Application ID:** `com.motataiwadyouth.namaz_reminder`
- **Native Kotlin Components (`android/app/src/main/kotlin/com/motataiwadyouth/namaz_reminder/`):**
  - `MainActivity.kt` (MethodChannel bridges for alarms & notifications)
  - `AlarmScheduler.kt` (`AlarmManager.setAlarmClock()`)
  - `AlarmReceiver.kt`, `AlarmForegroundService.kt`, `AlarmActivity.kt` (lock-screen alarm & challenge dismissal)
  - `BootReceiver.kt` (reboot/timezone alarm restoration)
  - `PrayerNotificationScheduler.kt`, `PrayerNotificationReceiver.kt` (5 daily Hadith-based notifications)
- **Database Schema (`app_database_io.dart`):** SQLite v3 (`user_profile`, `prayer_settings`, `prayer_timings`, `alarm_settings`, `notification_settings`, `daily_prayer_records`, `fajr_records`, `reminder_favourites`, `app_settings`).

---

## 3. Flutter Plugin Compatibility Table (iOS)

| Plugin | Version | iOS Compatible | Notes |
|---|---|---|---|
| `flutter_riverpod` | `^2.6.1` | Yes | Pure Dart |
| `sqflite` | `^2.4.2+1` | Yes | Native iOS SQLite |
| `shared_preferences` | `^2.5.6` | Yes | `NSUserDefaults` on iOS |
| `adhan`, `hijri`, `intl` | `^2.0.0+1`, `^3.0.1`, `^0.20.3` | Yes | Pure Dart |
| `geolocator` | `^14.1.2` | Yes | Requires `NSLocationWhenInUseUsageDescription` |
| `flutter_local_notifications` | `^22.3.3` | Yes | Uses `UNUserNotificationCenter` |
| `timezone`, `flutter_timezone` | `^0.11.2`, `^5.1.1` | Yes | Native iOS timezone lookup |
| `file_picker`, `share_plus`, `path_provider` | `^13.4.1`, `^13.3.1`, `^2.1.6` | Yes | Native iOS document picker & share sheet |
| `url_launcher`, `http` | `^6.3.3`, `^1.6.0` | Yes | `LSApplicationQueriesSchemes: mailto` configured |
| `sensors_plus` | `^7.1.1` | Yes | CoreMotion; requires `NSMotionUsageDescription` for Shake Challenge |

---

## 4. iOS Compatibility Gaps & Native Work Required

1. **Native iOS Fajr Alarm Bridge (`IosAlarmBridge` in `AppDelegate.swift`):**
   - `AlarmService` (`alarm_service_io.dart`) currently falls back to Flutter-level `syncIosFajrFallback` without a dedicated Swift `MethodChannel`.
   - Implement `com.motataiwadyouth.namaz_reminder/ios_alarm` in `AppDelegate.swift` using `AlarmKit` (guarded with `#if canImport(AlarmKit)` and `@available(iOS 26.0, *)`) and `UNUserNotificationCenter` (`UNNotificationInterruptionLevel.timeSensitive` on iOS 15+) as the fallback for iOS 13–25.
2. **iOS Project & `Info.plist`:**
   - Existing `PRODUCT_BUNDLE_IDENTIFIER`: `com.motataiwadyouth.namazReminder`.
   - Add `NSMotionUsageDescription` (for `sensors_plus` Shake Challenge) and `NSAlarmKitUsageDescription` (for iOS 26+ `AlarmKit`).
   - Add `ios/Podfile` (`platform :ios, '14.0'`) for reliable CocoaPods resolution in Codemagic.
3. **Codemagic Cloud Build (`codemagic.yaml`):**
   - Configure 3 independent workflows: `ios-unsigned-validation`, `ios-release`, and `android-regression`.

---

## 5. Android Regression Risks & Protection Strategy

- **Risk:** Editing `alarm_service_io.dart` or `notification_service_io.dart` could inadvertently alter Android scheduling.
- **Mitigation:** Never touch `android/` or Android Kotlin files; isolate all new iOS calls strictly inside `if (Platform.isIOS)` guards; verify with `flutter analyze`, `flutter test`, and `flutter build apk --debug`.
