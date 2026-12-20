# Architecture

## Requirements
* audio files are organized in folders
* only one folder can be opened at a time, but all can be closed
* NFC UIDs are used to be mapped to a audio file
* within one folder, only one NFC UID can be mapped to one audio file
* NFC UIDs can be mapped to multiple audio files across different folders

## Nearby share (see `plans/nearby_share_plan.md`, code in `lib/share/` and `android/.../nearby/`)
* folders and single songs can be sent to nearby devices; the receiver must accept the offer
* transports: same Wi-Fi (LAN) and Wi-Fi Direct – no Google Play Services (F-Droid compliant)
* the receiver is only visible while its Receive screen is open
* all transfers run over TLS with a per-install certificate (Hive box `nearby_share`, never part of backups); the sender also signs the handshake with its certificate key
* both devices show a verification code; after a successful share both remember each other (trusted devices, keyed by certificate fingerprint) and later shares skip the code check, but must still be accepted
* flat shares (single songs or one folder without sub-folders) can be merged into an existing folder; the target folder keeps its own settings and tag
* shared: audio files, sub-folders, connected NFC tags and all folder/song settings; never app-wide settings or tutorial flags; playback state is reset
* NFC tag conflicts: the receiver keeps its own tag connection, the sender's connection is discarded
* not a premium feature; on Google Play the free folder/song limits apply to what a free user receives

## Flavours
The app can be built with three flavors. Switch with `scripts/prepare_flavor.sh <github|fdroid|play>` (copies the matching pubspec and `lib/iap/` implementation and generates `lib/config/flavor_config.dart`).

All flavors additionally use Wi-Fi state/multicast and Wi-Fi Direct (NEARBY_WIFI_DEVICES, Android 13+) for nearby share. No location permission is requested (Google Play Families policy: the app targets children), so older devices share over the same Wi-Fi only.

* **Github**:
  * Contains all features, checks for updates on the Github release page.
  * Access: INTERNET, NFC, Wi-Fi/Wi-Fi Direct
* **F-Droid**:
  * Contains all features, gets updates from the F-Droid store.
  * Access: INTERNET (local network/downloads only, no tracking), NFC, Wi-Fi/Wi-Fi Direct
  * Must not depend on Google Play Services or proprietary libraries (e.g. no `in_app_purchase`).
* **Google Play**:
  * Limited features, extended features can be unlocked with a purchase. Gets updates from the Google Play Store.
  * Access: INTERNET, NFC, Wi-Fi/Wi-Fi Direct

## Tests
Run `flutter test` (use `flutter/bin/flutter` from the submodule). Tests must pass for every flavor; tests of flavor-specific code set `AppConfig.flavorOverride` instead of relying on the prepared flavor.

## Store screenshots
* `integration_test/screenshot_test.dart` seeds localized demo data and takes the screenshots for every language; `test_driver/integration_test.dart` writes them to `fastlane/metadata/android/<locale>/images/phoneScreenshots/` (replacing the old ones, only after all tests passed). `android/fastlane` is a symlink to `fastlane`, so F-Droid and the Play upload use the same files.
* Locally: start an Android emulator or connect a device and run `scripts/take_screenshots.sh [device id]`. It temporarily sets the screen to 1080x1920 @ 420 dpi (override with `SCREENSHOT_SIZE`/`SCREENSHOT_DENSITY`; Google Play needs an aspect ratio of at most 2:1) and runs in profile mode. Debug runs never capture screenshots, so they can be used as a dry run.
* CI: run the "Store Screenshots" workflow manually before tagging a release; it opens a PR with the new screenshots (F-Droid takes them from the tagged commit).
* When adding a language, add it to `_fastlaneLocales` and `_demoData` in the screenshot test.

## bump version
To bump the version, do the following:
1. Bump version `version: ` with version string and version code (MAJOR * 10000 + MINOR * 100 + PATCH) e.g. `version: 0.8.0+800` in:
   1. `pubspec.yaml`
   2. `pubspec.fdroid.yaml`
   3. `pubspec.play.yaml`
2. Bump the same version in Changelog.md e.g. `## [0.8.0]` and use the following format to describe the changes:
   * __Added__ for new features.
   * __Changed__ for changes in existing functionality.
   * __Deprecated__ for soon-to-be removed features.
   * __Removed__ for now removed features.
   * __Fixed__ for any bug fixes.
   * __Security__ in case of vulnerabilities.
3. The changelog and translations shall have a maximum of 500 characters in total.

# Security
* Never commit API keys or secrets
* Do not read .env files


# Translations
The app is translated into multiple languages. To add a new language, do the following:
1. add the app_[lang].arb file to the lib/l10n folder
2. run `flutter gen-l10n` to generate the translations
3. add the new language to `android/app/src/main/res/xml/locales_config.xml`