# iOS Build & Distribution Guide — Namaz Reminder

## Prerequisites (macOS Required)
1. A Mac running macOS with **Xcode** installed.
2. **Flutter SDK** and **CocoaPods** (`sudo gem install cocoapods`).
3. An **Apple Developer Program** account for TestFlight, App Store, or Ad Hoc distribution.

## Steps to Build & Distribute on macOS
1. Open Terminal in the project root and install dependencies:
   ```bash
   flutter pub get
   cd ios && pod install && cd ..
   ```
2. Open `ios/Runner.xcworkspace` in Xcode:
   - Select the **Runner** target → **Signing & Capabilities**.
   - Choose your **Team** and ensure **Bundle Identifier** (`com.motataiwadyouth.namazReminder`) is registered.
   - Add the **Time Sensitive Notifications** capability if distributing with time-sensitive Fajr reminders.
3. Build a signed release archive:
   ```bash
   flutter build ipa --release
   ```
   Or in Xcode: **Product → Archive**, then use **Distribute App**.

## Distribution Channels
- **TestFlight (Recommended for Testing):** Upload the archive to App Store Connect via Xcode Organizer and invite testers via TestFlight.
- **App Store (Public Release):** Submit the validated archive for App Store Review in App Store Connect.
- **Ad Hoc (Small Device Groups):** Export an Ad Hoc `.ipa` signed for registered device UDIDs.

## iOS Alarm Behavior Note
iOS does not allow third-party apps to launch a full-screen alarm over the lock screen from the background like Android's `AlarmManager`. Namaz Reminder uses time-sensitive local notifications on iOS, whose delivery and sound depend on iOS Notification and Focus/Mute settings.
