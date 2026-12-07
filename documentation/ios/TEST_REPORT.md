# Test & Verification Report — Namaz Reminder (Android Regression & iOS Readiness)

**Branch:** `feature/native-ios-support`  
**Host Environment:** Windows 11 (`x64`), Flutter `3.41.7`, Dart `3.11.5`

---

## 1. Automated Checks Executed on Windows

| Check | Result | Notes |
|---|---|---|
| `flutter pub get` | **PASSED** | Resolved all dependencies cleanly |
| `flutter analyze` | **PASSED** | `No issues found!` |
| `flutter test` | **PASSED** | `All tests passed!` (31/31 unit & widget tests) |
| `flutter build apk --debug` | **PASSED** | Built `build\app\outputs\flutter-apk\app-debug.apk` |
| `git diff main -- android/` | **PASSED** | 0 files modified in `android/` |

---

## 2. Feature & Platform Status Matrix

| Feature | Android Status | iOS Build / Code Status | Physical iPhone Testing Status | Remaining Limitations |
|---|---|---|---|---|
| Prayer Timings (`adhan`, Hanafi/Shafi, Timezones) | Verified & Unchanged | Shared Dart code verified | Pending physical iPhone | None |
| Location (GPS + Manual City Search) | Verified & Unchanged | `Info.plist` + `geolocator` configured | Pending physical iPhone | Requires user location grant for GPS; manual works offline |
| Fajr Wake-Up Alarm (Offsets + Manual Window) | Verified & Unchanged (`AlarmManager`) | Swift `MethodChannel` + `AlarmKit` guard + `UNUserNotificationCenter` | Pending physical iPhone | iOS < 26 cannot launch lock-screen override when app is killed |
| Alarm Dismissal Challenges (5 tasks + Normal) | Verified & Unchanged | `NSMotionUsageDescription` added for Shake Challenge | Pending physical iPhone | In-app challenge runs when opened from notification |
| Daily 5-Prayer Notifications (Hadith Rotation) | Verified & Unchanged | `flutter_local_notifications` + `UNUserNotificationCenterDelegate` | Pending physical iPhone | Respects iOS Focus/Mute unless Time Sensitive allowed |
| Salah Tracker, Progress, Calendar | Verified & Unchanged | Shared Flutter UI + `sqflite` iOS SQLite | Pending physical iPhone | None |
| Hadith Library & Favourites | Verified & Unchanged | Shared offline dataset & `sqflite` | Pending physical iPhone | None |
| Settings & JSON Backup/Restore | Verified & Unchanged | `file_picker` + `share_plus` + SQLite transaction | Pending physical iPhone | None |
| Codemagic Cloud macOS Build | N/A (`android-regression` configured) | `codemagic.yaml` configured (`ios-unsigned-validation`, `ios-release`) | Pending GitHub push + Codemagic trigger | Requires GitHub remote + Apple Developer key for signed `.ipa` |
