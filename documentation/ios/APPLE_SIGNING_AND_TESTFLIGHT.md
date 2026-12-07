# Apple Signing & TestFlight Preparation

## Prerequisites (External Authorization Required)
Producing a signed `.ipa` and uploading to TestFlight requires an active **Apple Developer Program** membership and an **App Store Connect API Key** (`.p8`). No Apple credentials or keys are stored in this repository.

## Steps When Apple Developer Membership Is Ready
1. **Create App ID:** In Apple Developer Portal, register Bundle ID `com.motataiwadyouth.namazReminder` (Explicit App ID).
2. **Generate App Store Connect API Key:** In App Store Connect → *Users and Access → Integrations → App Store Connect API*, create an API key with *App Manager* (or *Admin*) role and note the **Issuer ID**, **Key ID**, and `.p8` file.
3. **Connect Codemagic Integration:** In Codemagic → *Teams / Personal Account → Integrations → App Store Connect*, add the integration named **`NamazReminderASC`** (matching `codemagic.yaml`).
4. **Run `ios-release` Workflow:** Trigger `ios-release` on branch `feature/native-ios-support`. Codemagic executes `xcode-project use-profiles` and `flutter build ipa --release`.
5. **Enable TestFlight Publishing (Only When Ready):** In `codemagic.yaml`, set `submit_to_testflight: true` under `publishing.app_store_connect` after reviewing the signed `.ipa`.
