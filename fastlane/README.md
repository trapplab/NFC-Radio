fastlane documentation
----

# Installation

Make sure you have the latest version of the Xcode command line tools installed:

```sh
xcode-select --install
```

For _fastlane_ installation instructions, see [Installing _fastlane_](https://docs.fastlane.tools/#installing-fastlane)

# Available Actions

## Android

### android test

```sh
[bundle exec] fastlane android test
```

Runs all the tests

### android beta

```sh
[bundle exec] fastlane android beta
```

Submit a new Beta Build to Crashlytics Beta

### android deploy

```sh
[bundle exec] fastlane android deploy
```

Deploy a new version to the Google Play

### android open_test

```sh
[bundle exec] fastlane android open_test
```

Deploy to Open Testing (Beta)

----

This README.md is auto-generated and will be re-generated every time [_fastlane_](https://fastlane.tools) is run.

More information about _fastlane_ can be found on [fastlane.tools](https://fastlane.tools).

The documentation of _fastlane_ can be found on [docs.fastlane.tools](https://docs.fastlane.tools).

## Generate app images

```bash
# One-time setup
~/Android/Sdk/cmdline-tools/latest/bin/sdkmanager "emulator" "system-images;android-34;aosp_atd;x86_64"
~/Android/Sdk/cmdline-tools/latest/bin/avdmanager create avd -n screenshots -k "system-images;android-34;aosp_atd;x86_64" -d pixel_6

# Each time: start headless, wait for boot, take screenshots, shut down
~/Android/Sdk/emulator/emulator -avd screenshots -no-window -no-audio -no-boot-anim -no-snapshot -gpu swiftshader_indirect &
adb wait-for-device shell 'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 1; done'
./scripts/take_screenshots.sh
adb emu kill
```