
<!--
# Types of changes
[Source](https://keepachangelog.com/en/1.1.0/)

* __Added__ for new features.
* __Changed__ for changes in existing functionality.
* __Deprecated__ for soon-to-be removed features.
* __Removed__ for now removed features.
* __Fixed__ for any bug fixes.
* __Security__ in case of vulnerabilities.
-->

# Changelog

## [1.6.0]
### Added
- Audiobooks (m4b/m4a) with chapters can be split into one audio file per chapter
- Figures from the Ko-fi shop in the settings
### Changed
- Wi-Fi Direct needs Android 13 or newer, the location permission is no longer requested
- Donation link moved from Buy Me a Coffee to Ko-fi

## [1.5.1]
### Added
- Menu button on songs to edit them without a long press
### Changed
- File selection opens in the folder of the last added audio file
### Fixed
- After a single song no other song or folder starts automatically
- Wi-Fi Direct: devices are found when both are connected to different Wi-Fi networks

## [1.5.0]
### Added
- Nearby share: send folders or single audio files incl. NFC tags and folder settings to a device nearby via Wi-Fi or Wi-Fi Direct
- Received audio files can be added to an existing folder
- Trusted devices: after the first share no code check is needed

## [1.4.0]
### Changed
- Tag action is now set per folder: play/pause, next track or play while tag is present
- Import adds the backup to the existing data instead of replacing it, already used NFC tags are not connected
- Export can be limited to selected folders
### Fixed
- "Play next track on rescan" was ignored when "Pause when tag is removed" was enabled
- "Use This NFC" button disappeared shortly after scanning a tag for a folder

## [1.3.0]
### Added
- Import and Export option for app settings

## [1.2.0]
### Changed
- redesigned user interface: new folder cards, song tiles, player and settings
- Quick Connect moved to the top bar with step-by-step hints
- storage migrated to hive_ce, dependencies upgraded

### Fixed
- NFC playback during edit and Quick Connect mode
- faster pause when the NFC tag is removed

## [1.1.0]
### Added
- option to pause playback when the NFC tag is removed

## [1.0.0]
### Changed
- first stable release
- upgraded Flutter and dependencies
- fixed build pipelines

## [0.20.1]
### Added
- support for files in subfolders
- added paypal donation option 

## [0.20.0]
### Added
- support for files in subfolders
- added paypal donation option 

## [0.19.0]
### Added
- add a quick connect mode to bulk add nfc tags to songs and folders

## [0.18.1]
### Changed
- when rescan the tag a new random playlist is generated when the player is closed
- added option in folder to play new file on rescan
- grid view audio files
- 4 lines for long audio names

## [0.18.0]
### Changed
- when rescan the tag a new random playlist is generated when the player is closed
- added option in folder to play new file on rescan
- grid view audio files

## [0.17.0]
### Added
- Added sleep timer to settings menu.
### Fix
- fix screen flickering when moving the audio player slider

## [0.16.0]
### Added 
- Play complete folders as playlist from a NFC Tag
- possibility to add multiple audio files at once

## [0.15.1]
### Fixed
- try to fix fastlane push into the playstore
## Changed
- updated Readme
- rework links in settings menu

## [0.15.0]
### Added
- added setting to make audio player visible on lockscreen

## [0.14.1]
### Fixed
- link fastlane folder to android folder so fdroid and playstore toolchains can access
- fix edit file on already added audio files

## [0.14.0]
### Added
- Added ability to move and copy songs between folders via long-press on song cards.
- Show file index and total size in download.

## [0.13.0]
### Added
- Added buymeacoffee shop hint in settings menu.

## [0.12.0]
### Changed
- Updated logic how folders are handled, multiple folders can be opened now. The audio file form the topmost folder will be played.
- The same folders when closing the app will be opened again when starting the app again.

## [0.11.3]
### Fixed
- fix settings tutorial showing when already opened by user
- translate missing hardcoded ui strings

## [0.11.2]
### Fixed
- translate missing ui strings
- show info button in playstore version
- load older version from hivedb with default values

## [0.11.1]
### Fixed
- fixed github check for updates
- register android app as multilingual
- translated slider

## [0.11.0]
### Added
- Added internationalization on ui for German, English, Spanish, French, and Italian.

## [0.10.0]
### Added
- Added a color changer in the settings.
- Make Folders sortable
- Open org.fossify.voicerecorder to record audio files.
- added loop and save position to "add song" menu.

## [0.9.0]
### Changed
- Updated screen lock functionality to be easier visible and have a option to run in kiosk mode for better blocking of unwanted inputs.
- Added slide-to-lock to keep settings easily from children curios hands.

## [0.8.2]
### Added
- Introduced audio starter packs to include simply basic sounds for children.
- Added tutorial for first time users to help them get started.

## [0.8.1]
### Changed
- Some UI and usability improvements, from testers feedback
- Remove the INTERNET permission from the fdroid version. All flavours work fully offline, but github checks for updates and play for in app purchases.
- Opened file explorer filter so that not only audio files can be seen, but only audio files can be selected.

## [0.8.0]
### Changed
- Use file select to copy over files into apps local storage to make use of androids sandboxed design.
- Show given song name in the player when playing a song.

## [0.7.12]
### Changed
- Use fixed timestamps and javaversion in build.gradle to make build reproducible.

## [0.7.11]
### Changed
- Changed github toolchain to be similar to gitlabs configs for flutter build.

## [0.7.10]
### Fixed
- Make sure both builds (github and fdroid) are in the release.

## [0.7.9]
### Changed
- Release also a fdroid version in github to have a comparable version to the fdroid build.

## [0.7.8]
### Fixed
- Use flutter as a submodule in the github build to have reproducible build.

## [0.7.7]
### Fixed
- Fixed updated compare for latest github version

### Changed
- Updated app descriptions

## [0.7.6]
### Fixed
- Fixed script to prepare pubspec for fdroid version

## [0.7.5]
### Added
- Added a Playstore Version with In-App-Purchase, which is excluded in F-Droid an Github builds.

## [0.7.4]
### Changed
- included flutter as a submodule in the project.

## [0.7.3]
### Changed
- re add the google repsoitory as a dependency to the build.gradle file, to fix the github build. But make sure exluded google dependencies are not included in the build.

## [0.7.2]
### Changed
- Shrink apk file in the build settings to remove unused google libraries we don't want in the build.


## [0.7.1]
### Changed
- Make sure to exclude propietary google play core libraries in apk build for F-Droid compliance.

## [0.7.0]
### Changed
- Introduced reproducible builds

### Added
- Added versioning to work in fdroid toolchain

## [0.6.0]
### Changed
- Prepare Version to publish in F-Droid Store

### Added
- Added some documentation

## [0.5.0]
### Changed
- Sign deployed apks with secret key.
- Build apks only for arm64 architecture to have smaller apks.

## [0.4.0]
### Fixed
- Show add button always, even if not folders are visible
- build Github apk with Github Flavor to activate update mechanism.
- Don't play any file if no folder is opened

## [0.3.0]
### Added
- Introduced flavors to build for different plattforms
- Added update checker for github released version.

## [0.2.0]
### Added
- Added this changelog
- Added support to organize audio files in folders