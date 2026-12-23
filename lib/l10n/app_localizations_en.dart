// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'NFC Radio';

  @override
  String get appVersion => 'App Version';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get audioPacksTitle => 'Audio Packs';

  @override
  String get audioStarterPacks => 'Audio Starter Packs';

  @override
  String get browseAudioOnly => 'Browse audio files only';

  @override
  String get filterAudio => 'Filter: audio/*';

  @override
  String get filterAll => 'Filter: */*';

  @override
  String get useKioskMode => 'Use kiosk mode';

  @override
  String get requiresSystemAlertPermission => 'Requires SYSTEM_ALERT_WINDOW permission';

  @override
  String get nfcNotAvailable => 'NFC is not available on this device.';

  @override
  String get readyToScanNfc => 'Ready to scan NFC tags';

  @override
  String get scanningForNfc => 'Scanning for NFC tags...';

  @override
  String get scanningPaused => 'Scanning paused';

  @override
  String get startScanning => 'Start Scanning';

  @override
  String get stopScanning => 'Stop Scanning';

  @override
  String get noFoldersYet => 'No folders yet. Create a folder to organize your songs!';

  @override
  String get addNewFolder => 'Add New Folder';

  @override
  String get addAudioFile => 'Add Audio File';

  @override
  String get addMultipleAudioFiles => 'Add Multiple';

  @override
  String get addNewSong => 'Add New Song';

  @override
  String get editSong => 'Edit Song';

  @override
  String get playbackOptions => 'Playback Options';

  @override
  String get loopPlayback => 'Loop playback';

  @override
  String get rememberPosition => 'Remember position';

  @override
  String get nfcConfiguration => 'NFC Configuration';

  @override
  String get nfcAssignedReady => 'NFC is assigned and ready';

  @override
  String get waitingForNfc => 'Waiting for NFC tag...';

  @override
  String newNfcDetected(Object nfcId) {
    return 'New NFC detected: $nfcId...';
  }

  @override
  String get useThisNfc => 'Use This NFC';

  @override
  String get nfcTagAlreadyConnected => 'NFC Tag Already Connected';

  @override
  String get nfcAlreadyConnectedTo => 'This NFC tag is already connected to:';

  @override
  String get replaceConnectionQuestion => 'Do you want to replace the connection?';

  @override
  String get keepExisting => 'Keep Existing';

  @override
  String get replaceConnection => 'Replace Connection';

  @override
  String get cancel => 'Cancel';

  @override
  String get create => 'Create';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get deleteAll => 'Delete All';

  @override
  String get editFolder => 'Edit Folder';

  @override
  String get deleteFolder => 'Delete Folder';

  @override
  String get deleteSong => 'Delete Song';

  @override
  String get folderName => 'Folder Name';

  @override
  String get audioSource => 'Audio Source';

  @override
  String get title => 'Title';

  @override
  String get areYouSureDeleteFolder => 'Are you sure you want to delete this folder?';

  @override
  String songsInFolder(Object count) {
    return 'Songs in folder: $count';
  }

  @override
  String get noteDeleteSongs => 'Note: All songs in this folder and their audio files will also be deleted.';

  @override
  String get areYouSureDeleteSong => 'Are you sure you want to delete this song?';

  @override
  String nfcMappingRemoved(Object nfcId) {
    return 'This will also remove the NFC mapping for: $nfcId';
  }

  @override
  String get audioFileDeleted => 'The audio file will also be deleted from the app storage.';

  @override
  String get upgradeToPremium => 'Upgrade to Premium';

  @override
  String get freeVersionLimit => 'In the free version you can add up to 2 folders with 6 audio files each.';

  @override
  String get upgradeToUnlock => 'Upgrade to Premium to unlock unlimited folders and audio files, and support the developers!';

  @override
  String get later => 'Later';

  @override
  String get upgrade => 'Upgrade';

  @override
  String get storageDebug => '🗄️ Storage Debug';

  @override
  String get storageServiceStatus => 'Storage Service Status:';

  @override
  String initialized(Object status) {
    return 'Initialized: $status';
  }

  @override
  String platform(Object platform) {
    return 'Platform: $platform';
  }

  @override
  String get storageStatistics => 'Storage Statistics:';

  @override
  String get iapPremiumStatus => 'IAP/Premium Status:';

  @override
  String premiumStatus(Object status) {
    return 'Premium: $status';
  }

  @override
  String get premiumNotAvailable => 'Premium: N/A (non-GP flavor)';

  @override
  String get actions => 'Actions:';

  @override
  String get logDebugInfo => 'Log Debug Info';

  @override
  String get forceReinitialize => 'Force Reinitialize';

  @override
  String get clearAllData => 'Clear All Data';

  @override
  String get logPremiumStatus => 'Log Premium Status';

  @override
  String get clearPremiumStatus => 'Clear Premium Status';

  @override
  String get close => 'Close';

  @override
  String get debugInformation => '🔍 Debug Information';

  @override
  String get nfcServiceStatus => 'NFC Service Status:';

  @override
  String nfcAvailable(Object status) {
    return 'NFC Available: $status';
  }

  @override
  String nfcScanning(Object status) {
    return 'NFC Scanning: $status';
  }

  @override
  String currentUuid(Object uuid) {
    return 'Current UUID: $uuid';
  }

  @override
  String get musicPlayerStatus => 'Music Player Status:';

  @override
  String currentState(Object state) {
    return 'Current State: $state';
  }

  @override
  String isPlaying(Object status) {
    return 'Is Playing: $status';
  }

  @override
  String isPaused(Object status) {
    return 'Is Paused: $status';
  }

  @override
  String currentFile(Object file) {
    return 'Current File: $file';
  }

  @override
  String position(Object position) {
    return 'Position: $position';
  }

  @override
  String get songsMappings => 'Songs & Mappings:';

  @override
  String totalSongs(Object count) {
    return 'Total Songs: $count';
  }

  @override
  String songWithUuid(Object index, Object title, Object uuid) {
    return 'Song $index: $title (UUID: $uuid)';
  }

  @override
  String get flavorInformation => 'Flavor Information:';

  @override
  String githubRelease(Object status) {
    return 'GitHub Release: $status';
  }

  @override
  String fdroidRelease(Object status) {
    return 'F-Droid Release: $status';
  }

  @override
  String googlePlayRelease(Object status) {
    return 'Google Play Release: $status';
  }

  @override
  String get testPlayerState => 'Test Player State';

  @override
  String get forceProcessUuid => 'Force Process UUID';

  @override
  String get resetTutorial => 'Reset Tutorial';

  @override
  String importQuestion(Object name) {
    return 'Import \"$name\"?';
  }

  @override
  String importDescription(Object count) {
    return 'This will download $count audio files and create a new folder.';
  }

  @override
  String get importButton => 'Import';

  @override
  String get downloadingAudioFiles => 'Downloading audio files...';

  @override
  String importSuccess(Object name) {
    return 'Successfully imported \"$name\"';
  }

  @override
  String importFailed(Object name) {
    return 'Failed to import any files from \"$name\"';
  }

  @override
  String get partialImport => 'Partial Import';

  @override
  String importedFiles(Object failed, Object success) {
    return 'Imported $success files, but $failed files failed to download:';
  }

  @override
  String get ok => 'OK';

  @override
  String failedToImport(Object error) {
    return 'Failed to import folder: $error';
  }

  @override
  String updateAvailable(Object version) {
    return 'Update v$version available';
  }

  @override
  String get newVersionAvailable => 'A new version is available on GitHub.';

  @override
  String get changelog => 'Changelog:';

  @override
  String get noChangelog => 'No changelog provided.';

  @override
  String get downloadUpdate => 'Download';

  @override
  String get latestVersion => 'You are on the latest version.';

  @override
  String updateCheckFailed(Object error) {
    return 'Error checking for updates: $error';
  }

  @override
  String get loadedData => '🎵 Loaded your saved songs, folders, and NFC mappings!';

  @override
  String get failedToLoadData => '⚠️ Failed to load saved data. App will work with empty data.';

  @override
  String get couldNotLoadTemplates => 'Could not load templates.';

  @override
  String get retry => 'Retry';

  @override
  String get nfcLinkedAutomatically => '🔗 NFC tag linked automatically';

  @override
  String audioSelected(Object name) {
    return '📥 Audio selected: $name';
  }

  @override
  String get rejectedInvalidAudio => '❌ Rejected: Selected file is not a valid audio file.';

  @override
  String get cannotSaveInvalidAudio => '❌ Cannot save: File is not a valid audio file.';

  @override
  String get failedToLaunchAudioPicker => '❌ Failed to launch audio picker';

  @override
  String get nfcTagLinked => '🔗 NFC tag linked automatically';

  @override
  String get storageReinitialized => 'Storage reinitialized';

  @override
  String reinitializationFailed(Object error) {
    return 'Reinitialization failed: $error';
  }

  @override
  String get allStorageDataCleared => 'All storage data cleared';

  @override
  String clearFailed(Object error) {
    return 'Clear failed: $error';
  }

  @override
  String get storageDebugInfoLogged => 'Storage debug info logged to console';

  @override
  String get debugInfoLogged => 'Debug info logged to console';

  @override
  String get stateTestLogged => 'State test logged to console';

  @override
  String nfcOperationFailed(Object error) {
    return 'NFC operation failed: $error';
  }

  @override
  String get forceProcessedUuid => 'Force processed current UUID';

  @override
  String get tutorialReset => 'Tutorial reset - will show on next restart';

  @override
  String failedToOpenLink(Object error) {
    return '❌ Failed to open link: $error';
  }

  @override
  String get slideToLock => 'Slide to lock';

  @override
  String get screenLocked => 'Screen Locked';

  @override
  String get swipeUpToUnlock => '3-Finger Swipe Up to Unlock';

  @override
  String get tutorialAddFolderTitle => 'Create Music Collections';

  @override
  String get tutorialAddFolderDesc => 'Tap \"Add New Folder\" to create folders and organize your audio files collection.';

  @override
  String get tutorialAddSongTitle => 'Add Your Songs';

  @override
  String get tutorialAddSongDesc => 'Once a folder is created, tap \"Add Audio File\" to select audio files from your device.';

  @override
  String get tutorialAttachFileTitle => 'Select Audio File';

  @override
  String get tutorialAttachFileDesc => 'Tap the paperclip icon to select an audio file from your device.';

  @override
  String get tutorialConnectNfcTitle => 'Connect NFC Tag';

  @override
  String get tutorialConnectNfcDesc => 'Near any NFC tag to the back of your phone until it vibrates to connect the tag to the audio file for playback.';

  @override
  String get tutorialSettingsTitle => 'Settings & Starter Packs';

  @override
  String get tutorialSettingsDesc => 'Open the settings menu to find audio starter packs and other options.';

  @override
  String get limitReached => 'Limit Reached';

  @override
  String get folderLimitReached => 'You have reached the limit of 2 folders. To add more, please upgrade to the premium version.';

  @override
  String get songLimitReached => 'You have reached the limit of 6 songs per folder. To add more, please upgrade to the premium version.';

  @override
  String get themeColor => 'Theme Color';

  @override
  String lastDetected(Object uuid) {
    return 'Last detected: $uuid';
  }

  @override
  String assignedNfc(Object id) {
    return 'Assigned NFC: $id...';
  }

  @override
  String get edit => 'Edit';

  @override
  String get connected => 'Connected';

  @override
  String get nfcScanningStarted => 'NFC scanning started';

  @override
  String get nfcScanningStopped => 'NFC scanning stopped';

  @override
  String get stopNfc => 'Stop NFC';

  @override
  String get startNfc => 'Start NFC';

  @override
  String storageError(Object error, Object operation) {
    return 'Storage Error: Failed to $operation. Error: $error';
  }

  @override
  String get white => 'White';

  @override
  String get cappuccino => 'Cappuccino';

  @override
  String get black => 'Black';

  @override
  String get needNfcTagsTitle => 'Want some extras?';

  @override
  String get songActions => 'Song Actions';

  @override
  String get moveToFolder => 'Move to Folder...';

  @override
  String get copyToFolder => 'Copy to Folder...';

  @override
  String get moveSongToFolder => 'Move Song to Folder';

  @override
  String get copySongToFolder => 'Copy Song to Folder';

  @override
  String songMovedToFolder(Object folderName) {
    return 'Song moved to \"$folderName\"';
  }

  @override
  String songCopiedToFolder(Object folderName) {
    return 'Song copied to \"$folderName\"';
  }

  @override
  String get nfcConflictDetected => 'NFC Conflict Detected';

  @override
  String get nfcConflictDescription => 'The target folder already has a song connected to the same NFC tag.';

  @override
  String nfcTagId(Object nfcId) {
    return 'NFC Tag: $nfcId...';
  }

  @override
  String get existingSongInFolder => 'Existing song in folder:';

  @override
  String get whatWouldYouLikeToDo => 'What would you like to do?';

  @override
  String get moveWithoutNfc => 'Move/Copy without NFC';

  @override
  String get replaceNfcConnection => 'Replace NFC Connection';

  @override
  String get showAudioControlsOnLockscreen => 'Show audio controls on lockscreen';

  @override
  String get connectNfc => 'Connect NFC';

  @override
  String get disconnectNfc => 'Disconnect NFC';

  @override
  String get shufflePlayback => 'Shuffle';

  @override
  String get loopPlaylist => 'Loop Playlist';

  @override
  String get nfcTagMode => 'Tag action';

  @override
  String get nfcTagModeToggle => 'Play/pause';

  @override
  String get nfcTagModeToggleDescription => 'Each scan toggles play and pause.';

  @override
  String get nfcTagModeNextTrack => 'Next track';

  @override
  String get nfcTagModeNextTrackDescription => 'Each scan plays the next track. A song tag restarts the song.';

  @override
  String get nfcTagModePlayWhilePresent => 'Play while tag is present';

  @override
  String get nfcTagModePlayWhilePresentDescription => 'Placing the tag plays, removing it pauses.';

  @override
  String get folderHasNoSongs => 'Folder has no songs to play';

  @override
  String get nfcAlreadyConnectedToFolder => 'This NFC tag is already connected to folder:';

  @override
  String get nfcAlreadyConnectedToSongInFolder => 'This NFC tag is already connected to a song in this folder:';

  @override
  String filesAdded(Object count) {
    return '$count audio files added';
  }

  @override
  String get scanNfcForFolder => 'Scan NFC Tag for Folder';

  @override
  String get holdNfcTagNearDevice => 'Hold an NFC tag near your device to connect it to this folder.';

  @override
  String get folderNfcConnected => 'NFC tag connected to folder';

  @override
  String get sleepTimer => 'Sleep Timer';

  @override
  String get sleepTimerDuration => 'Duration';

  @override
  String sleepTimerMinutes(Object minutes) {
    return '$minutes min';
  }

  @override
  String get autoSleepTimer => 'Auto-enable';

  @override
  String get autoSleepTimerDescription => 'Automatically start sleep timer on playback';

  @override
  String get restrictToHours => 'Only during certain hours';

  @override
  String get sleepTimerFrom => 'From';

  @override
  String get sleepTimerTo => 'To';

  @override
  String sleepTimerRemaining(Object time) {
    return 'Sleep: $time';
  }

  @override
  String get sleepTimerCancelled => 'Sleep timer cancelled';

  @override
  String get quickConnectTagMode => 'Quick Connect Tag Mode';

  @override
  String get quickConnectSelectFirst => 'Please select an audio file or folder first';

  @override
  String get addSubfolder => 'Add Subfolder';

  @override
  String get noSubfoldersYet => 'No subfolders yet. Add a subfolder!';

  @override
  String deleteGroupWarning(int subCount, int songCount) {
    return 'This will delete $subCount subfolder(s) and $songCount song(s).';
  }

  @override
  String get convertToGroup => 'Convert to Group';

  @override
  String get convertToGroupDescription => 'Your songs will be moved into a new subfolder. The folder becomes a group you can add more subfolders to.';

  @override
  String get subfolderName => 'Subfolder Name';

  @override
  String get convert => 'Convert';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get moreActions => 'More actions';

  @override
  String get done => 'Done';

  @override
  String get quickConnectHint => 'Tap an audio file or folder, then hold an NFC tag to your phone.';

  @override
  String quickConnectHoldTag(String name) {
    return 'Now hold an NFC tag to your phone to connect \"$name\".';
  }

  @override
  String audioFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count audio files',
      one: '1 audio file',
      zero: 'No audio files',
    );
    return '$_temp0';
  }

  @override
  String subfolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count subfolders',
      one: '1 subfolder',
    );
    return '$_temp0';
  }

  @override
  String get emptyStateTitle => 'Let\'s build your radio';

  @override
  String get figuresSection => 'Figures';

  @override
  String get couldNotLoadFigures => 'Could not load figures';

  @override
  String get figureFree => 'Free';

  @override
  String get figuresShowAll => 'Show all';

  @override
  String get aboutSection => 'About';

  @override
  String get backupSection => 'Backup';

  @override
  String get exportBackup => 'Export data';

  @override
  String get exportBackupDescription => 'Save audio files and settings as a ZIP file';

  @override
  String get importBackup => 'Import data';

  @override
  String get importBackupDescription => 'Add audio files and folders from a ZIP file';

  @override
  String get creatingBackup => 'Creating backup...';

  @override
  String get restoringBackup => 'Importing backup...';

  @override
  String exportBackupSuccess(String location) {
    return 'Backup saved: $location';
  }

  @override
  String exportBackupFailed(String error) {
    return 'Export failed: $error';
  }

  @override
  String get importBackupTitle => 'Import backup?';

  @override
  String get importBackupWarning => 'The folders and audio files of the backup are added to your existing data. Nothing is deleted. NFC tags that are already connected stay with your existing folders and audio files and are not connected to the imported ones.';

  @override
  String importBackupSuccess(int folders, int songs) {
    return 'Imported $folders folders and $songs audio files';
  }

  @override
  String importBackupTagsUnlinked(int count) {
    return '$count NFC tags were already in use and were not connected';
  }

  @override
  String importBackupLimitReached(int folders, int songs) {
    return 'Limit of the free version reached: $folders folders and $songs audio files were not imported';
  }

  @override
  String importBackupFailed(String error) {
    return 'Import failed: $error';
  }

  @override
  String get invalidBackupFile => 'The selected file is not a valid NFC Radio backup.';

  @override
  String get exportPremiumRequired => 'Exporting your data is a Premium feature. Upgrade to Premium to export all audio files and settings.';

  @override
  String get exportSelectTitle => 'What do you want to export?';

  @override
  String get exportEverything => 'Everything';

  @override
  String get exportEverythingDescription => 'All folders, audio files and settings';

  @override
  String get exportButton => 'Export';

  @override
  String get nearbyShareSection => 'Nearby share';

  @override
  String get nearbySend => 'Send';

  @override
  String get nearbySendDescription => 'Send folders and audio files to a device nearby';

  @override
  String get nearbyReceive => 'Receive';

  @override
  String get nearbyReceiveDescription => 'Make this device visible for nearby senders';

  @override
  String get nearbySendToDevice => 'Send to nearby device';

  @override
  String get nearbySendTitle => 'Send';

  @override
  String get nearbySelectContent => 'What do you want to send?';

  @override
  String get nearbySelectHint => 'Folders are sent with their subfolders, NFC tags and settings.';

  @override
  String nearbySelectionSummary(int folders, int songs) {
    return '$folders folders, $songs single audio files';
  }

  @override
  String nearbyFolderContent(int count) {
    return '$count audio files';
  }

  @override
  String get nearbyNext => 'Next';

  @override
  String get nearbyChooseDevice => 'Choose a device';

  @override
  String get nearbySearching => 'Searching for nearby devices…';

  @override
  String get nearbySearchHint => 'On the other device, open NFC Radio and choose Settings → Nearby share → Receive.';

  @override
  String get nearbyViaWifi => 'Wi-Fi';

  @override
  String get nearbyViaWifiDirect => 'Wi-Fi Direct';

  @override
  String get nearbyWifiOff => 'Wi-Fi is off. Turn it on to find nearby devices.';

  @override
  String get nearbyTurnOnWifi => 'Turn on';

  @override
  String get nearbyWifiDirectUnsupported => 'Wi-Fi Direct needs Android 13 or newer. Both devices must be in the same Wi-Fi.';

  @override
  String get nearbyWifiDirectNoPermission => 'Without the permission, only devices in the same Wi-Fi can be found.';

  @override
  String get nearbyGrantPermission => 'Allow';

  @override
  String get nearbyWifiDirectFailed => 'Wi-Fi Direct could not be started. Devices in the same Wi-Fi can still be found.';

  @override
  String get nearbyPermissionTitle => 'Share without a Wi-Fi network';

  @override
  String get nearbyPermissionText => 'To share without a common Wi-Fi network, NFC Radio uses Wi-Fi Direct. Android requires the \"Nearby devices\" permission for this. NFC Radio does not use your location.';

  @override
  String get nearbyNotNow => 'Not now';

  @override
  String get nearbyContinue => 'Continue';

  @override
  String get nearbyPreparing => 'Preparing…';

  @override
  String nearbyConnecting(String device) {
    return 'Connecting to $device…';
  }

  @override
  String nearbyConnectingWifiDirect(String device) {
    return 'Connecting to $device via Wi-Fi Direct…';
  }

  @override
  String nearbyWaitingForAccept(String device) {
    return 'Waiting for $device to accept…';
  }

  @override
  String get nearbyVerificationCode => 'Verification code';

  @override
  String get nearbyCompareCode => 'Check that the other device shows the same code.';

  @override
  String nearbySending(String device) {
    return 'Sending to $device…';
  }

  @override
  String nearbyProgress(String done, String total) {
    return '$done of $total';
  }

  @override
  String get nearbySent => 'Sent';

  @override
  String get nearbySendFailed => 'Sending failed';

  @override
  String get nearbyReceiveFailed => 'Receiving failed';

  @override
  String nearbyResultMerged(int count, String folder) {
    return '$count audio files added to \"$folder\"';
  }

  @override
  String nearbyResultDuplicates(int count) {
    return '$count audio files were already in the folder';
  }

  @override
  String get nearbyErrorDeclined => 'The other device declined.';

  @override
  String get nearbyErrorBusy => 'The other device is busy with another transfer.';

  @override
  String get nearbyErrorTimeout => 'No answer from the other device.';

  @override
  String get nearbyErrorVersion => 'The other device uses an incompatible version of NFC Radio. Please update both apps.';

  @override
  String get nearbyErrorTooLarge => 'The share is too large.';

  @override
  String get nearbyErrorNoSpace => 'Not enough free storage on the receiving device.';

  @override
  String get nearbyErrorConnect => 'Could not connect to the other device.';

  @override
  String get nearbyErrorTransfer => 'The transfer was interrupted.';

  @override
  String get nearbyErrorImport => 'The received data could not be imported.';

  @override
  String get nearbyErrorCancelled => 'The transfer was cancelled.';

  @override
  String get nearbyReceiveTitle => 'Receive';

  @override
  String nearbyVisibleAs(String name) {
    return 'Visible as $name';
  }

  @override
  String get nearbyRename => 'Change device name';

  @override
  String get nearbyDeviceName => 'Device name';

  @override
  String get nearbyWaitingForSender => 'Waiting for a sender…';

  @override
  String get nearbyReceiveHint => 'On the other device, open NFC Radio, choose Settings → Nearby share → Send and select this device.';

  @override
  String get nearbyLanVisible => 'Visible in the Wi-Fi network';

  @override
  String get nearbyLanNotVisible => 'Not visible in the Wi-Fi network';

  @override
  String get nearbyWifiDirectActive => 'Visible via Wi-Fi Direct';

  @override
  String get nearbyVisibilityEnded => 'This device is no longer visible.';

  @override
  String get nearbyBeVisibleAgain => 'Be visible again';

  @override
  String nearbyReceiving(String device) {
    return 'Receiving from $device…';
  }

  @override
  String get nearbyImporting => 'Importing…';

  @override
  String get nearbyReceived => 'Received';

  @override
  String nearbyOfferTitle(String device) {
    return '$device wants to send you';
  }

  @override
  String nearbyOfferStats(int songs, int tags, String size) {
    return '$songs audio files, $tags NFC tags, $size';
  }

  @override
  String nearbyOfferMore(int count) {
    return 'and $count more';
  }

  @override
  String get nearbyOfferTagNote => 'NFC tags already used on this device keep their current connection.';

  @override
  String get nearbyImportAsNewFolder => 'Import as new folder';

  @override
  String get nearbyAddToFolder => 'Add to existing folder';

  @override
  String nearbyOfferLimitPreview(int folders, int songs) {
    return 'Free version: $folders folders and $songs audio files will not be imported.';
  }

  @override
  String get nearbyAccept => 'Accept';

  @override
  String get nearbyDecline => 'Decline';

  @override
  String get nearbySharedSongsFolder => 'Shared audio files';

  @override
  String nearbyOfferMergeLimitPreview(int songs) {
    return 'Free version: up to $songs audio files will not be added.';
  }

  @override
  String get nearbyTrustedDevice => 'Trusted device';

  @override
  String get nearbyTrustedNoCode => 'You have shared with this device before. No need to compare a code.';

  @override
  String get nearbyIdentityChanged => 'This device has a different identity than at your last share, for example after reinstalling NFC Radio. Compare the code carefully.';

  @override
  String get nearbyTrustedDevicesTitle => 'Trusted devices';

  @override
  String get nearbyTrustedDevicesEmpty => 'No trusted devices yet. Devices are remembered after a successful share.';

  @override
  String get nearbyTrustedDevicesHint => 'Shares with these devices need no code check. You still have to accept each share.';

  @override
  String get nearbyForget => 'Forget';

  @override
  String get audiobookChaptersTitle => 'Chapters found';

  @override
  String audiobookChaptersMessage(Object count, Object title) {
    return '\"$title\" has $count chapters. Add each chapter as its own audio file?';
  }

  @override
  String get keepAsOneFile => 'Keep as one file';

  @override
  String get splitIntoChapters => 'Split into chapters';

  @override
  String get splittingChapters => 'Splitting into chapters…';

  @override
  String get splitChaptersFailed => 'Could not split the file into chapters. It was added as one file.';
}
