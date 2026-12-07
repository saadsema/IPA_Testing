# iOS Implementation Guide — Namaz Reminder

## Overview
Native iOS support is integrated directly into the existing **Namaz Reminder** Flutter codebase on branch `feature/native-ios-support` without altering Android behavior.

## Configuration Summary
- **Bundle Identifier:** `com.motataiwadyouth.namazReminder` (`ios/Runner.xcodeproj/project.pbxproj`)
- **Display Name:** `Namaz Reminder` (`CFBundleDisplayName`)
- **Deployment Target:** `iOS 14.0` (`ios/Podfile` and `Runner.xcodeproj`)
- **Permissions (`ios/Runner/Info.plist`):**
  - `NSLocationWhenInUseUsageDescription`: Optional GPS prayer-time calculation
  - `NSMotionUsageDescription`: CoreMotion accelerometer during optional Shake Challenge
  - `NSAlarmKitUsageDescription`: AlarmKit scheduling on iOS 26+
  - `LSApplicationQueriesSchemes`: `mailto` for support email (`saadsema41@gmail.com`)

## Shared vs. Platform Code
- **Shared Flutter UI & Business Logic:** All screens (`Home`, `Prayer Timings`, `Fajr Alarm`, `Dismissal Challenges`, `Notifications`, `Salah Tracker`, `Progress`, `Calendar`, `Hadith & Favourites`, `Settings`, `Backup & Restore`) and Riverpod state are reused directly.
- **SQLite Persistence (`sqflite`):** Uses native iOS SQLite via `app_database_io.dart` and `app_repository_io.dart` with the exact same schema v3 as Android.
- **Native Swift Bridge (`ios/Runner/AppDelegate.swift`):** Registers `MethodChannel("com.motataiwadyouth.namaz_reminder/ios_alarm")` for `checkPermissions`, `scheduleFajrAlarm`, `cancelFajrAlarm`, and `triggerTestAlarm`.
