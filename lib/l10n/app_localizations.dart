import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('it')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'NFC Radio'**
  String get appTitle;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'App Version'**
  String get appVersion;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @audioPacksTitle.
  ///
  /// In en, this message translates to:
  /// **'Audio Packs'**
  String get audioPacksTitle;

  /// No description provided for @audioStarterPacks.
  ///
  /// In en, this message translates to:
  /// **'Audio Starter Packs'**
  String get audioStarterPacks;

  /// No description provided for @browseAudioOnly.
  ///
  /// In en, this message translates to:
  /// **'Browse audio files only'**
  String get browseAudioOnly;

  /// No description provided for @filterAudio.
  ///
  /// In en, this message translates to:
  /// **'Filter: audio/*'**
  String get filterAudio;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'Filter: */*'**
  String get filterAll;

  /// No description provided for @useKioskMode.
  ///
  /// In en, this message translates to:
  /// **'Use kiosk mode'**
  String get useKioskMode;

  /// No description provided for @requiresSystemAlertPermission.
  ///
  /// In en, this message translates to:
  /// **'Requires SYSTEM_ALERT_WINDOW permission'**
  String get requiresSystemAlertPermission;

  /// No description provided for @nfcNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'NFC is not available on this device.'**
  String get nfcNotAvailable;

  /// No description provided for @readyToScanNfc.
  ///
  /// In en, this message translates to:
  /// **'Ready to scan NFC tags'**
  String get readyToScanNfc;

  /// No description provided for @scanningForNfc.
  ///
  /// In en, this message translates to:
  /// **'Scanning for NFC tags...'**
  String get scanningForNfc;

  /// No description provided for @scanningPaused.
  ///
  /// In en, this message translates to:
  /// **'Scanning paused'**
  String get scanningPaused;

  /// No description provided for @startScanning.
  ///
  /// In en, this message translates to:
  /// **'Start Scanning'**
  String get startScanning;

  /// No description provided for @stopScanning.
  ///
  /// In en, this message translates to:
  /// **'Stop Scanning'**
  String get stopScanning;

  /// No description provided for @noFoldersYet.
  ///
  /// In en, this message translates to:
  /// **'No folders yet. Create a folder to organize your songs!'**
  String get noFoldersYet;

  /// No description provided for @addNewFolder.
  ///
  /// In en, this message translates to:
  /// **'Add New Folder'**
  String get addNewFolder;

  /// No description provided for @addAudioFile.
  ///
  /// In en, this message translates to:
  /// **'Add Audio File'**
  String get addAudioFile;

  /// No description provided for @addMultipleAudioFiles.
  ///
  /// In en, this message translates to:
  /// **'Add Multiple'**
  String get addMultipleAudioFiles;

  /// No description provided for @addNewSong.
  ///
  /// In en, this message translates to:
  /// **'Add New Song'**
  String get addNewSong;

  /// No description provided for @editSong.
  ///
  /// In en, this message translates to:
  /// **'Edit Song'**
  String get editSong;

  /// No description provided for @playbackOptions.
  ///
  /// In en, this message translates to:
  /// **'Playback Options'**
  String get playbackOptions;

  /// No description provided for @loopPlayback.
  ///
  /// In en, this message translates to:
  /// **'Loop playback'**
  String get loopPlayback;

  /// No description provided for @rememberPosition.
  ///
  /// In en, this message translates to:
  /// **'Remember position'**
  String get rememberPosition;

  /// No description provided for @nfcConfiguration.
  ///
  /// In en, this message translates to:
  /// **'NFC Configuration'**
  String get nfcConfiguration;

  /// No description provided for @nfcAssignedReady.
  ///
  /// In en, this message translates to:
  /// **'NFC is assigned and ready'**
  String get nfcAssignedReady;

  /// No description provided for @waitingForNfc.
  ///
  /// In en, this message translates to:
  /// **'Waiting for NFC tag...'**
  String get waitingForNfc;

  /// No description provided for @newNfcDetected.
  ///
  /// In en, this message translates to:
  /// **'New NFC detected: {nfcId}...'**
  String newNfcDetected(Object nfcId);

  /// No description provided for @useThisNfc.
  ///
  /// In en, this message translates to:
  /// **'Use This NFC'**
  String get useThisNfc;

  /// No description provided for @nfcTagAlreadyConnected.
  ///
  /// In en, this message translates to:
  /// **'NFC Tag Already Connected'**
  String get nfcTagAlreadyConnected;

  /// No description provided for @nfcAlreadyConnectedTo.
  ///
  /// In en, this message translates to:
  /// **'This NFC tag is already connected to:'**
  String get nfcAlreadyConnectedTo;

  /// No description provided for @replaceConnectionQuestion.
  ///
  /// In en, this message translates to:
  /// **'Do you want to replace the connection?'**
  String get replaceConnectionQuestion;

  /// No description provided for @keepExisting.
  ///
  /// In en, this message translates to:
  /// **'Keep Existing'**
  String get keepExisting;

  /// No description provided for @replaceConnection.
  ///
  /// In en, this message translates to:
  /// **'Replace Connection'**
  String get replaceConnection;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete All'**
  String get deleteAll;

  /// No description provided for @editFolder.
  ///
  /// In en, this message translates to:
  /// **'Edit Folder'**
  String get editFolder;

  /// No description provided for @deleteFolder.
  ///
  /// In en, this message translates to:
  /// **'Delete Folder'**
  String get deleteFolder;

  /// No description provided for @deleteSong.
  ///
  /// In en, this message translates to:
  /// **'Delete Song'**
  String get deleteSong;

  /// No description provided for @folderName.
  ///
  /// In en, this message translates to:
  /// **'Folder Name'**
  String get folderName;

  /// No description provided for @audioSource.
  ///
  /// In en, this message translates to:
  /// **'Audio Source'**
  String get audioSource;

  /// No description provided for @title.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get title;

  /// No description provided for @areYouSureDeleteFolder.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this folder?'**
  String get areYouSureDeleteFolder;

  /// No description provided for @songsInFolder.
  ///
  /// In en, this message translates to:
  /// **'Songs in folder: {count}'**
  String songsInFolder(Object count);

  /// No description provided for @noteDeleteSongs.
  ///
  /// In en, this message translates to:
  /// **'Note: All songs in this folder and their audio files will also be deleted.'**
  String get noteDeleteSongs;

  /// No description provided for @areYouSureDeleteSong.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this song?'**
  String get areYouSureDeleteSong;

  /// No description provided for @nfcMappingRemoved.
  ///
  /// In en, this message translates to:
  /// **'This will also remove the NFC mapping for: {nfcId}'**
  String nfcMappingRemoved(Object nfcId);

  /// No description provided for @audioFileDeleted.
  ///
  /// In en, this message translates to:
  /// **'The audio file will also be deleted from the app storage.'**
  String get audioFileDeleted;

  /// No description provided for @upgradeToPremium.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to Premium'**
  String get upgradeToPremium;

  /// No description provided for @freeVersionLimit.
  ///
  /// In en, this message translates to:
  /// **'In the free version you can add up to 2 folders with 6 audio files each.'**
  String get freeVersionLimit;

  /// No description provided for @upgradeToUnlock.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to Premium to unlock unlimited folders and audio files, and support the developers!'**
  String get upgradeToUnlock;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @upgrade.
  ///
  /// In en, this message translates to:
  /// **'Upgrade'**
  String get upgrade;

  /// No description provided for @storageDebug.
  ///
  /// In en, this message translates to:
  /// **'🗄️ Storage Debug'**
  String get storageDebug;

  /// No description provided for @storageServiceStatus.
  ///
  /// In en, this message translates to:
  /// **'Storage Service Status:'**
  String get storageServiceStatus;

  /// No description provided for @initialized.
  ///
  /// In en, this message translates to:
  /// **'Initialized: {status}'**
  String initialized(Object status);

  /// No description provided for @platform.
  ///
  /// In en, this message translates to:
  /// **'Platform: {platform}'**
  String platform(Object platform);

  /// No description provided for @storageStatistics.
  ///
  /// In en, this message translates to:
  /// **'Storage Statistics:'**
  String get storageStatistics;

  /// No description provided for @iapPremiumStatus.
  ///
  /// In en, this message translates to:
  /// **'IAP/Premium Status:'**
  String get iapPremiumStatus;

  /// No description provided for @premiumStatus.
  ///
  /// In en, this message translates to:
  /// **'Premium: {status}'**
  String premiumStatus(Object status);

  /// No description provided for @premiumNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Premium: N/A (non-GP flavor)'**
  String get premiumNotAvailable;

  /// No description provided for @actions.
  ///
  /// In en, this message translates to:
  /// **'Actions:'**
  String get actions;

  /// No description provided for @logDebugInfo.
  ///
  /// In en, this message translates to:
  /// **'Log Debug Info'**
  String get logDebugInfo;

  /// No description provided for @forceReinitialize.
  ///
  /// In en, this message translates to:
  /// **'Force Reinitialize'**
  String get forceReinitialize;

  /// No description provided for @clearAllData.
  ///
  /// In en, this message translates to:
  /// **'Clear All Data'**
  String get clearAllData;

  /// No description provided for @logPremiumStatus.
  ///
  /// In en, this message translates to:
  /// **'Log Premium Status'**
  String get logPremiumStatus;

  /// No description provided for @clearPremiumStatus.
  ///
  /// In en, this message translates to:
  /// **'Clear Premium Status'**
  String get clearPremiumStatus;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @debugInformation.
  ///
  /// In en, this message translates to:
  /// **'🔍 Debug Information'**
  String get debugInformation;

  /// No description provided for @nfcServiceStatus.
  ///
  /// In en, this message translates to:
  /// **'NFC Service Status:'**
  String get nfcServiceStatus;

  /// No description provided for @nfcAvailable.
  ///
  /// In en, this message translates to:
  /// **'NFC Available: {status}'**
  String nfcAvailable(Object status);

  /// No description provided for @nfcScanning.
  ///
  /// In en, this message translates to:
  /// **'NFC Scanning: {status}'**
  String nfcScanning(Object status);

  /// No description provided for @currentUuid.
  ///
  /// In en, this message translates to:
  /// **'Current UUID: {uuid}'**
  String currentUuid(Object uuid);

  /// No description provided for @musicPlayerStatus.
  ///
  /// In en, this message translates to:
  /// **'Music Player Status:'**
  String get musicPlayerStatus;

  /// No description provided for @currentState.
  ///
  /// In en, this message translates to:
  /// **'Current State: {state}'**
  String currentState(Object state);

  /// No description provided for @isPlaying.
  ///
  /// In en, this message translates to:
  /// **'Is Playing: {status}'**
  String isPlaying(Object status);

  /// No description provided for @isPaused.
  ///
  /// In en, this message translates to:
  /// **'Is Paused: {status}'**
  String isPaused(Object status);

  /// No description provided for @currentFile.
  ///
  /// In en, this message translates to:
  /// **'Current File: {file}'**
  String currentFile(Object file);

  /// No description provided for @position.
  ///
  /// In en, this message translates to:
  /// **'Position: {position}'**
  String position(Object position);

  /// No description provided for @songsMappings.
  ///
  /// In en, this message translates to:
  /// **'Songs & Mappings:'**
  String get songsMappings;

  /// No description provided for @totalSongs.
  ///
  /// In en, this message translates to:
  /// **'Total Songs: {count}'**
  String totalSongs(Object count);

  /// No description provided for @songWithUuid.
  ///
  /// In en, this message translates to:
  /// **'Song {index}: {title} (UUID: {uuid})'**
  String songWithUuid(Object index, Object title, Object uuid);

  /// No description provided for @flavorInformation.
  ///
  /// In en, this message translates to:
  /// **'Flavor Information:'**
  String get flavorInformation;

  /// No description provided for @githubRelease.
  ///
  /// In en, this message translates to:
  /// **'GitHub Release: {status}'**
  String githubRelease(Object status);

  /// No description provided for @fdroidRelease.
  ///
  /// In en, this message translates to:
  /// **'F-Droid Release: {status}'**
  String fdroidRelease(Object status);

  /// No description provided for @googlePlayRelease.
  ///
  /// In en, this message translates to:
  /// **'Google Play Release: {status}'**
  String googlePlayRelease(Object status);

  /// No description provided for @testPlayerState.
  ///
  /// In en, this message translates to:
  /// **'Test Player State'**
  String get testPlayerState;

  /// No description provided for @forceProcessUuid.
  ///
  /// In en, this message translates to:
  /// **'Force Process UUID'**
  String get forceProcessUuid;

  /// No description provided for @resetTutorial.
  ///
  /// In en, this message translates to:
  /// **'Reset Tutorial'**
  String get resetTutorial;

  /// No description provided for @importQuestion.
  ///
  /// In en, this message translates to:
  /// **'Import \"{name}\"?'**
  String importQuestion(Object name);

  /// No description provided for @importDescription.
  ///
  /// In en, this message translates to:
  /// **'This will download {count} audio files and create a new folder.'**
  String importDescription(Object count);

  /// No description provided for @importButton.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importButton;

  /// No description provided for @downloadingAudioFiles.
  ///
  /// In en, this message translates to:
  /// **'Downloading audio files...'**
  String get downloadingAudioFiles;

  /// No description provided for @importSuccess.
  ///
  /// In en, this message translates to:
  /// **'Successfully imported \"{name}\"'**
  String importSuccess(Object name);

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to import any files from \"{name}\"'**
  String importFailed(Object name);

  /// No description provided for @partialImport.
  ///
  /// In en, this message translates to:
  /// **'Partial Import'**
  String get partialImport;

  /// No description provided for @importedFiles.
  ///
  /// In en, this message translates to:
  /// **'Imported {success} files, but {failed} files failed to download:'**
  String importedFiles(Object failed, Object success);

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @failedToImport.
  ///
  /// In en, this message translates to:
  /// **'Failed to import folder: {error}'**
  String failedToImport(Object error);

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Update v{version} available'**
  String updateAvailable(Object version);

  /// No description provided for @newVersionAvailable.
  ///
  /// In en, this message translates to:
  /// **'A new version is available on GitHub.'**
  String get newVersionAvailable;

  /// No description provided for @changelog.
  ///
  /// In en, this message translates to:
  /// **'Changelog:'**
  String get changelog;

  /// No description provided for @noChangelog.
  ///
  /// In en, this message translates to:
  /// **'No changelog provided.'**
  String get noChangelog;

  /// No description provided for @downloadUpdate.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get downloadUpdate;

  /// No description provided for @latestVersion.
  ///
  /// In en, this message translates to:
  /// **'You are on the latest version.'**
  String get latestVersion;

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Error checking for updates: {error}'**
  String updateCheckFailed(Object error);

  /// No description provided for @loadedData.
  ///
  /// In en, this message translates to:
  /// **'🎵 Loaded your saved songs, folders, and NFC mappings!'**
  String get loadedData;

  /// No description provided for @failedToLoadData.
  ///
  /// In en, this message translates to:
  /// **'⚠️ Failed to load saved data. App will work with empty data.'**
  String get failedToLoadData;

  /// No description provided for @couldNotLoadTemplates.
  ///
  /// In en, this message translates to:
  /// **'Could not load templates.'**
  String get couldNotLoadTemplates;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @nfcLinkedAutomatically.
  ///
  /// In en, this message translates to:
  /// **'🔗 NFC tag linked automatically'**
  String get nfcLinkedAutomatically;

  /// No description provided for @audioSelected.
  ///
  /// In en, this message translates to:
  /// **'📥 Audio selected: {name}'**
  String audioSelected(Object name);

  /// No description provided for @rejectedInvalidAudio.
  ///
  /// In en, this message translates to:
  /// **'❌ Rejected: Selected file is not a valid audio file.'**
  String get rejectedInvalidAudio;

  /// No description provided for @cannotSaveInvalidAudio.
  ///
  /// In en, this message translates to:
  /// **'❌ Cannot save: File is not a valid audio file.'**
  String get cannotSaveInvalidAudio;

  /// No description provided for @failedToLaunchAudioPicker.
  ///
  /// In en, this message translates to:
  /// **'❌ Failed to launch audio picker'**
  String get failedToLaunchAudioPicker;

  /// No description provided for @nfcTagLinked.
  ///
  /// In en, this message translates to:
  /// **'🔗 NFC tag linked automatically'**
  String get nfcTagLinked;

  /// No description provided for @storageReinitialized.
  ///
  /// In en, this message translates to:
  /// **'Storage reinitialized'**
  String get storageReinitialized;

  /// No description provided for @reinitializationFailed.
  ///
  /// In en, this message translates to:
  /// **'Reinitialization failed: {error}'**
  String reinitializationFailed(Object error);

  /// No description provided for @allStorageDataCleared.
  ///
  /// In en, this message translates to:
  /// **'All storage data cleared'**
  String get allStorageDataCleared;

  /// No description provided for @clearFailed.
  ///
  /// In en, this message translates to:
  /// **'Clear failed: {error}'**
  String clearFailed(Object error);

  /// No description provided for @storageDebugInfoLogged.
  ///
  /// In en, this message translates to:
  /// **'Storage debug info logged to console'**
  String get storageDebugInfoLogged;

  /// No description provided for @debugInfoLogged.
  ///
  /// In en, this message translates to:
  /// **'Debug info logged to console'**
  String get debugInfoLogged;

  /// No description provided for @stateTestLogged.
  ///
  /// In en, this message translates to:
  /// **'State test logged to console'**
  String get stateTestLogged;

  /// No description provided for @nfcOperationFailed.
  ///
  /// In en, this message translates to:
  /// **'NFC operation failed: {error}'**
  String nfcOperationFailed(Object error);

  /// No description provided for @forceProcessedUuid.
  ///
  /// In en, this message translates to:
  /// **'Force processed current UUID'**
  String get forceProcessedUuid;

  /// No description provided for @tutorialReset.
  ///
  /// In en, this message translates to:
  /// **'Tutorial reset - will show on next restart'**
  String get tutorialReset;

  /// No description provided for @failedToOpenLink.
  ///
  /// In en, this message translates to:
  /// **'❌ Failed to open link: {error}'**
  String failedToOpenLink(Object error);

  /// No description provided for @slideToLock.
  ///
  /// In en, this message translates to:
  /// **'Slide to lock'**
  String get slideToLock;

  /// No description provided for @screenLocked.
  ///
  /// In en, this message translates to:
  /// **'Screen Locked'**
  String get screenLocked;

  /// No description provided for @swipeUpToUnlock.
  ///
  /// In en, this message translates to:
  /// **'3-Finger Swipe Up to Unlock'**
  String get swipeUpToUnlock;

  /// No description provided for @tutorialAddFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Music Collections'**
  String get tutorialAddFolderTitle;

  /// No description provided for @tutorialAddFolderDesc.
  ///
  /// In en, this message translates to:
  /// **'Tap \"Add New Folder\" to create folders and organize your audio files collection.'**
  String get tutorialAddFolderDesc;

  /// No description provided for @tutorialAddSongTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Your Songs'**
  String get tutorialAddSongTitle;

  /// No description provided for @tutorialAddSongDesc.
  ///
  /// In en, this message translates to:
  /// **'Once a folder is created, tap \"Add Audio File\" to select audio files from your device.'**
  String get tutorialAddSongDesc;

  /// No description provided for @tutorialAttachFileTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Audio File'**
  String get tutorialAttachFileTitle;

  /// No description provided for @tutorialAttachFileDesc.
  ///
  /// In en, this message translates to:
  /// **'Tap the paperclip icon to select an audio file from your device.'**
  String get tutorialAttachFileDesc;

  /// No description provided for @tutorialConnectNfcTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect NFC Tag'**
  String get tutorialConnectNfcTitle;

  /// No description provided for @tutorialConnectNfcDesc.
  ///
  /// In en, this message translates to:
  /// **'Near any NFC tag to the back of your phone until it vibrates to connect the tag to the audio file for playback.'**
  String get tutorialConnectNfcDesc;

  /// No description provided for @tutorialSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings & Starter Packs'**
  String get tutorialSettingsTitle;

  /// No description provided for @tutorialSettingsDesc.
  ///
  /// In en, this message translates to:
  /// **'Open the settings menu to find audio starter packs and other options.'**
  String get tutorialSettingsDesc;

  /// No description provided for @limitReached.
  ///
  /// In en, this message translates to:
  /// **'Limit Reached'**
  String get limitReached;

  /// No description provided for @folderLimitReached.
  ///
  /// In en, this message translates to:
  /// **'You have reached the limit of 2 folders. To add more, please upgrade to the premium version.'**
  String get folderLimitReached;

  /// No description provided for @songLimitReached.
  ///
  /// In en, this message translates to:
  /// **'You have reached the limit of 6 songs per folder. To add more, please upgrade to the premium version.'**
  String get songLimitReached;

  /// No description provided for @themeColor.
  ///
  /// In en, this message translates to:
  /// **'Theme Color'**
  String get themeColor;

  /// No description provided for @lastDetected.
  ///
  /// In en, this message translates to:
  /// **'Last detected: {uuid}'**
  String lastDetected(Object uuid);

  /// No description provided for @assignedNfc.
  ///
  /// In en, this message translates to:
  /// **'Assigned NFC: {id}...'**
  String assignedNfc(Object id);

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @connected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get connected;

  /// No description provided for @nfcScanningStarted.
  ///
  /// In en, this message translates to:
  /// **'NFC scanning started'**
  String get nfcScanningStarted;

  /// No description provided for @nfcScanningStopped.
  ///
  /// In en, this message translates to:
  /// **'NFC scanning stopped'**
  String get nfcScanningStopped;

  /// No description provided for @stopNfc.
  ///
  /// In en, this message translates to:
  /// **'Stop NFC'**
  String get stopNfc;

  /// No description provided for @startNfc.
  ///
  /// In en, this message translates to:
  /// **'Start NFC'**
  String get startNfc;

  /// No description provided for @storageError.
  ///
  /// In en, this message translates to:
  /// **'Storage Error: Failed to {operation}. Error: {error}'**
  String storageError(Object error, Object operation);

  /// No description provided for @white.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get white;

  /// No description provided for @cappuccino.
  ///
  /// In en, this message translates to:
  /// **'Cappuccino'**
  String get cappuccino;

  /// No description provided for @black.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get black;

  /// No description provided for @needNfcTagsTitle.
  ///
  /// In en, this message translates to:
  /// **'Want some extras?'**
  String get needNfcTagsTitle;

  /// No description provided for @songActions.
  ///
  /// In en, this message translates to:
  /// **'Song Actions'**
  String get songActions;

  /// No description provided for @moveToFolder.
  ///
  /// In en, this message translates to:
  /// **'Move to Folder...'**
  String get moveToFolder;

  /// No description provided for @copyToFolder.
  ///
  /// In en, this message translates to:
  /// **'Copy to Folder...'**
  String get copyToFolder;

  /// No description provided for @moveSongToFolder.
  ///
  /// In en, this message translates to:
  /// **'Move Song to Folder'**
  String get moveSongToFolder;

  /// No description provided for @copySongToFolder.
  ///
  /// In en, this message translates to:
  /// **'Copy Song to Folder'**
  String get copySongToFolder;

  /// No description provided for @songMovedToFolder.
  ///
  /// In en, this message translates to:
  /// **'Song moved to \"{folderName}\"'**
  String songMovedToFolder(Object folderName);

  /// No description provided for @songCopiedToFolder.
  ///
  /// In en, this message translates to:
  /// **'Song copied to \"{folderName}\"'**
  String songCopiedToFolder(Object folderName);

  /// No description provided for @nfcConflictDetected.
  ///
  /// In en, this message translates to:
  /// **'NFC Conflict Detected'**
  String get nfcConflictDetected;

  /// No description provided for @nfcConflictDescription.
  ///
  /// In en, this message translates to:
  /// **'The target folder already has a song connected to the same NFC tag.'**
  String get nfcConflictDescription;

  /// No description provided for @nfcTagId.
  ///
  /// In en, this message translates to:
  /// **'NFC Tag: {nfcId}...'**
  String nfcTagId(Object nfcId);

  /// No description provided for @existingSongInFolder.
  ///
  /// In en, this message translates to:
  /// **'Existing song in folder:'**
  String get existingSongInFolder;

  /// No description provided for @whatWouldYouLikeToDo.
  ///
  /// In en, this message translates to:
  /// **'What would you like to do?'**
  String get whatWouldYouLikeToDo;

  /// No description provided for @moveWithoutNfc.
  ///
  /// In en, this message translates to:
  /// **'Move/Copy without NFC'**
  String get moveWithoutNfc;

  /// No description provided for @replaceNfcConnection.
  ///
  /// In en, this message translates to:
  /// **'Replace NFC Connection'**
  String get replaceNfcConnection;

  /// No description provided for @showAudioControlsOnLockscreen.
  ///
  /// In en, this message translates to:
  /// **'Show audio controls on lockscreen'**
  String get showAudioControlsOnLockscreen;

  /// No description provided for @connectNfc.
  ///
  /// In en, this message translates to:
  /// **'Connect NFC'**
  String get connectNfc;

  /// No description provided for @disconnectNfc.
  ///
  /// In en, this message translates to:
  /// **'Disconnect NFC'**
  String get disconnectNfc;

  /// No description provided for @shufflePlayback.
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get shufflePlayback;

  /// No description provided for @loopPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Loop Playlist'**
  String get loopPlaylist;

  /// No description provided for @nfcTagMode.
  ///
  /// In en, this message translates to:
  /// **'Tag action'**
  String get nfcTagMode;

  /// No description provided for @nfcTagModeToggle.
  ///
  /// In en, this message translates to:
  /// **'Play/pause'**
  String get nfcTagModeToggle;

  /// No description provided for @nfcTagModeToggleDescription.
  ///
  /// In en, this message translates to:
  /// **'Each scan toggles play and pause.'**
  String get nfcTagModeToggleDescription;

  /// No description provided for @nfcTagModeNextTrack.
  ///
  /// In en, this message translates to:
  /// **'Next track'**
  String get nfcTagModeNextTrack;

  /// No description provided for @nfcTagModeNextTrackDescription.
  ///
  /// In en, this message translates to:
  /// **'Each scan plays the next track. A song tag restarts the song.'**
  String get nfcTagModeNextTrackDescription;

  /// No description provided for @nfcTagModePlayWhilePresent.
  ///
  /// In en, this message translates to:
  /// **'Play while tag is present'**
  String get nfcTagModePlayWhilePresent;

  /// No description provided for @nfcTagModePlayWhilePresentDescription.
  ///
  /// In en, this message translates to:
  /// **'Placing the tag plays, removing it pauses.'**
  String get nfcTagModePlayWhilePresentDescription;

  /// No description provided for @folderHasNoSongs.
  ///
  /// In en, this message translates to:
  /// **'Folder has no songs to play'**
  String get folderHasNoSongs;

  /// No description provided for @nfcAlreadyConnectedToFolder.
  ///
  /// In en, this message translates to:
  /// **'This NFC tag is already connected to folder:'**
  String get nfcAlreadyConnectedToFolder;

  /// No description provided for @nfcAlreadyConnectedToSongInFolder.
  ///
  /// In en, this message translates to:
  /// **'This NFC tag is already connected to a song in this folder:'**
  String get nfcAlreadyConnectedToSongInFolder;

  /// No description provided for @filesAdded.
  ///
  /// In en, this message translates to:
  /// **'{count} audio files added'**
  String filesAdded(Object count);

  /// No description provided for @scanNfcForFolder.
  ///
  /// In en, this message translates to:
  /// **'Scan NFC Tag for Folder'**
  String get scanNfcForFolder;

  /// No description provided for @holdNfcTagNearDevice.
  ///
  /// In en, this message translates to:
  /// **'Hold an NFC tag near your device to connect it to this folder.'**
  String get holdNfcTagNearDevice;

  /// No description provided for @folderNfcConnected.
  ///
  /// In en, this message translates to:
  /// **'NFC tag connected to folder'**
  String get folderNfcConnected;

  /// No description provided for @sleepTimer.
  ///
  /// In en, this message translates to:
  /// **'Sleep Timer'**
  String get sleepTimer;

  /// No description provided for @sleepTimerDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get sleepTimerDuration;

  /// No description provided for @sleepTimerMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String sleepTimerMinutes(Object minutes);

  /// No description provided for @autoSleepTimer.
  ///
  /// In en, this message translates to:
  /// **'Auto-enable'**
  String get autoSleepTimer;

  /// No description provided for @autoSleepTimerDescription.
  ///
  /// In en, this message translates to:
  /// **'Automatically start sleep timer on playback'**
  String get autoSleepTimerDescription;

  /// No description provided for @restrictToHours.
  ///
  /// In en, this message translates to:
  /// **'Only during certain hours'**
  String get restrictToHours;

  /// No description provided for @sleepTimerFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get sleepTimerFrom;

  /// No description provided for @sleepTimerTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get sleepTimerTo;

  /// No description provided for @sleepTimerRemaining.
  ///
  /// In en, this message translates to:
  /// **'Sleep: {time}'**
  String sleepTimerRemaining(Object time);

  /// No description provided for @sleepTimerCancelled.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer cancelled'**
  String get sleepTimerCancelled;

  /// No description provided for @quickConnectTagMode.
  ///
  /// In en, this message translates to:
  /// **'Quick Connect Tag Mode'**
  String get quickConnectTagMode;

  /// No description provided for @quickConnectSelectFirst.
  ///
  /// In en, this message translates to:
  /// **'Please select an audio file or folder first'**
  String get quickConnectSelectFirst;

  /// No description provided for @addSubfolder.
  ///
  /// In en, this message translates to:
  /// **'Add Subfolder'**
  String get addSubfolder;

  /// No description provided for @noSubfoldersYet.
  ///
  /// In en, this message translates to:
  /// **'No subfolders yet. Add a subfolder!'**
  String get noSubfoldersYet;

  /// No description provided for @deleteGroupWarning.
  ///
  /// In en, this message translates to:
  /// **'This will delete {subCount} subfolder(s) and {songCount} song(s).'**
  String deleteGroupWarning(int subCount, int songCount);

  /// No description provided for @convertToGroup.
  ///
  /// In en, this message translates to:
  /// **'Convert to Group'**
  String get convertToGroup;

  /// No description provided for @convertToGroupDescription.
  ///
  /// In en, this message translates to:
  /// **'Your songs will be moved into a new subfolder. The folder becomes a group you can add more subfolders to.'**
  String get convertToGroupDescription;

  /// No description provided for @subfolderName.
  ///
  /// In en, this message translates to:
  /// **'Subfolder Name'**
  String get subfolderName;

  /// No description provided for @convert.
  ///
  /// In en, this message translates to:
  /// **'Convert'**
  String get convert;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @moreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get moreActions;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @quickConnectHint.
  ///
  /// In en, this message translates to:
  /// **'Tap an audio file or folder, then hold an NFC tag to your phone.'**
  String get quickConnectHint;

  /// No description provided for @quickConnectHoldTag.
  ///
  /// In en, this message translates to:
  /// **'Now hold an NFC tag to your phone to connect \"{name}\".'**
  String quickConnectHoldTag(String name);

  /// No description provided for @audioFileCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No audio files} =1{1 audio file} other{{count} audio files}}'**
  String audioFileCount(int count);

  /// No description provided for @subfolderCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 subfolder} other{{count} subfolders}}'**
  String subfolderCount(int count);

  /// No description provided for @emptyStateTitle.
  ///
  /// In en, this message translates to:
  /// **'Let\'s build your radio'**
  String get emptyStateTitle;

  /// No description provided for @aboutSection.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutSection;

  /// No description provided for @backupSection.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backupSection;

  /// No description provided for @exportBackup.
  ///
  /// In en, this message translates to:
  /// **'Export data'**
  String get exportBackup;

  /// No description provided for @exportBackupDescription.
  ///
  /// In en, this message translates to:
  /// **'Save audio files and settings as a ZIP file'**
  String get exportBackupDescription;

  /// No description provided for @importBackup.
  ///
  /// In en, this message translates to:
  /// **'Import data'**
  String get importBackup;

  /// No description provided for @importBackupDescription.
  ///
  /// In en, this message translates to:
  /// **'Add audio files and folders from a ZIP file'**
  String get importBackupDescription;

  /// No description provided for @creatingBackup.
  ///
  /// In en, this message translates to:
  /// **'Creating backup...'**
  String get creatingBackup;

  /// No description provided for @restoringBackup.
  ///
  /// In en, this message translates to:
  /// **'Importing backup...'**
  String get restoringBackup;

  /// No description provided for @exportBackupSuccess.
  ///
  /// In en, this message translates to:
  /// **'Backup saved: {location}'**
  String exportBackupSuccess(String location);

  /// No description provided for @exportBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {error}'**
  String exportBackupFailed(String error);

  /// No description provided for @importBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Import backup?'**
  String get importBackupTitle;

  /// No description provided for @importBackupWarning.
  ///
  /// In en, this message translates to:
  /// **'The folders and audio files of the backup are added to your existing data. Nothing is deleted. NFC tags that are already connected stay with your existing folders and audio files and are not connected to the imported ones.'**
  String get importBackupWarning;

  /// No description provided for @importBackupSuccess.
  ///
  /// In en, this message translates to:
  /// **'Imported {folders} folders and {songs} audio files'**
  String importBackupSuccess(int folders, int songs);

  /// No description provided for @importBackupTagsUnlinked.
  ///
  /// In en, this message translates to:
  /// **'{count} NFC tags were already in use and were not connected'**
  String importBackupTagsUnlinked(int count);

  /// No description provided for @importBackupLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Limit of the free version reached: {folders} folders and {songs} audio files were not imported'**
  String importBackupLimitReached(int folders, int songs);

  /// No description provided for @importBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed: {error}'**
  String importBackupFailed(String error);

  /// No description provided for @invalidBackupFile.
  ///
  /// In en, this message translates to:
  /// **'The selected file is not a valid NFC Radio backup.'**
  String get invalidBackupFile;

  /// No description provided for @exportPremiumRequired.
  ///
  /// In en, this message translates to:
  /// **'Exporting your data is a Premium feature. Upgrade to Premium to export all audio files and settings.'**
  String get exportPremiumRequired;

  /// No description provided for @exportSelectTitle.
  ///
  /// In en, this message translates to:
  /// **'What do you want to export?'**
  String get exportSelectTitle;

  /// No description provided for @exportEverything.
  ///
  /// In en, this message translates to:
  /// **'Everything'**
  String get exportEverything;

  /// No description provided for @exportEverythingDescription.
  ///
  /// In en, this message translates to:
  /// **'All folders, audio files and settings'**
  String get exportEverythingDescription;

  /// No description provided for @exportButton.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportButton;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['de', 'en', 'es', 'fr', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de': return AppLocalizationsDe();
    case 'en': return AppLocalizationsEn();
    case 'es': return AppLocalizationsEs();
    case 'fr': return AppLocalizationsFr();
    case 'it': return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
