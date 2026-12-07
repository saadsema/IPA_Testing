# Namaz Reminder for iOS

- **Version:** 1.0.0 (Build 1)
- **Minimum iOS Version:** iOS 13.0
- **Bundle Identifier:** `com.motataiwadyouth.namazReminder`
- **Display Name:** Namaz Reminder

## Current Build Status
The Flutter source code and Xcode project (`ios/`) are configured and ready for iOS, including:
- `CFBundleDisplayName`: `Namaz Reminder`
- `NSLocationWhenInUseUsageDescription` in `ios/Runner/Info.plist`
- `UNUserNotificationCenter.current().delegate = self` in `ios/Runner/AppDelegate.swift`
- Time-sensitive local notification fallback for Fajr wake-up reminders

An installable `.ipa` is **not** included because building and signing an iOS `.ipa` requires a **Mac with Xcode** and an **Apple Developer** signing certificate and provisioning profile. See `INSTALLATION_GUIDE.md` for step-by-step instructions.
