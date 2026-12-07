# Codemagic Cloud Build Setup (Windows 11 Workflow)

Because this project is developed on Windows 11 without a local MacBook or Xcode, all macOS iOS builds run in **Codemagic** using [codemagic.yaml](file:///c:/projects/namazReminderApp/codemagic.yaml).

## Workflows Defined in `codemagic.yaml`
1. **`ios-unsigned-validation`** (`mac_mini_m2`)
   - Runs `flutter pub get`, `flutter analyze`, `flutter test`, `cd ios && pod install`, and `flutter build ios --release --no-codesign`.
   - Requires **zero** Apple signing credentials.
2. **`ios-release`** (`mac_mini_m2`)
   - Builds a signed `.ipa` using automatic App Store Connect code signing (`bundle_identifier: com.motataiwadyouth.namazReminder`, `integrations.app_store_connect: NamazReminderASC`).
   - Saves `build/ios/ipa/*.ipa` and Xcode logs.
3. **`android-regression`** (`linux_x2`)
   - Runs `flutter pub get`, `flutter analyze`, `flutter test`, and `flutter build apk --debug` to verify Android remains intact.

## Connecting Your Repository to Codemagic
1. Push branch `feature/native-ios-support` to your GitHub repository:
   ```bash
   git remote add origin <YOUR_GITHUB_REPO_URL>
   git push -u origin feature/native-ios-support
   ```
2. Sign in to **Codemagic** (`codemagic.io`) with your GitHub account.
3. Click **Add application** -> select your GitHub repository -> choose **Flutter App (via codemagic.yaml)**.
4. Select branch `feature/native-ios-support` and run **`ios-unsigned-validation`** first to verify cloud macOS compilation and CocoaPods resolution.
5. Run **`android-regression`** to verify Android parity in CI.
