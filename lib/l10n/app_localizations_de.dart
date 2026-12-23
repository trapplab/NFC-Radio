// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'NFC Radio';

  @override
  String get appVersion => 'App-Version';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get audioPacksTitle => 'Audio-Pakete';

  @override
  String get audioStarterPacks => 'Audio-Starterpakete';

  @override
  String get browseAudioOnly => 'Nur Audiodateien durchsuchen';

  @override
  String get filterAudio => 'Filter: audio/*';

  @override
  String get filterAll => 'Filter: */*';

  @override
  String get useKioskMode => 'Kiosk-Modus verwenden';

  @override
  String get requiresSystemAlertPermission => 'Benötigt SYSTEM_ALERT_WINDOW-Berechtigung';

  @override
  String get nfcNotAvailable => 'NFC ist auf diesem Gerät nicht verfügbar.';

  @override
  String get readyToScanNfc => 'Bereit zum Scannen von NFC-Tags';

  @override
  String get scanningForNfc => 'Scanne nach NFC-Tags...';

  @override
  String get scanningPaused => 'Scannen pausiert';

  @override
  String get startScanning => 'Scannen starten';

  @override
  String get stopScanning => 'Scannen stoppen';

  @override
  String get noFoldersYet => 'Noch keine Ordner. Erstellen Sie einen Ordner, um Ihre Lieder zu organisieren!';

  @override
  String get addNewFolder => 'Neuen Ordner hinzufügen';

  @override
  String get addAudioFile => 'Audiodatei hinzufügen';

  @override
  String get addMultipleAudioFiles => 'Mehrere hinzufügen';

  @override
  String get addNewSong => 'Neues Lied hinzufügen';

  @override
  String get editSong => 'Lied bearbeiten';

  @override
  String get playbackOptions => 'Wiedergabeoptionen';

  @override
  String get loopPlayback => 'Wiedergabe wiederholen';

  @override
  String get rememberPosition => 'Position merken';

  @override
  String get nfcConfiguration => 'NFC-Konfiguration';

  @override
  String get nfcAssignedReady => 'NFC ist zugewiesen und bereit';

  @override
  String get waitingForNfc => 'Warte auf NFC-Tag...';

  @override
  String newNfcDetected(Object nfcId) {
    return 'Neuer NFC erkannt: $nfcId...';
  }

  @override
  String get useThisNfc => 'Diesen NFC verwenden';

  @override
  String get nfcTagAlreadyConnected => 'NFC-Tag bereits verbunden';

  @override
  String get nfcAlreadyConnectedTo => 'Dieser NFC-Tag ist bereits verbunden mit:';

  @override
  String get replaceConnectionQuestion => 'Möchten Sie die Verbindung ersetzen?';

  @override
  String get keepExisting => 'Bestehende behalten';

  @override
  String get replaceConnection => 'Verbindung ersetzen';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get create => 'Erstellen';

  @override
  String get save => 'Speichern';

  @override
  String get delete => 'Löschen';

  @override
  String get deleteAll => 'Alles löschen';

  @override
  String get editFolder => 'Ordner bearbeiten';

  @override
  String get deleteFolder => 'Ordner löschen';

  @override
  String get deleteSong => 'Lied löschen';

  @override
  String get folderName => 'Ordnername';

  @override
  String get audioSource => 'Audioquelle';

  @override
  String get title => 'Titel';

  @override
  String get areYouSureDeleteFolder => 'Sind Sie sicher, dass Sie diesen Ordner löschen möchten?';

  @override
  String songsInFolder(Object count) {
    return 'Lieder im Ordner: $count';
  }

  @override
  String get noteDeleteSongs => 'Hinweis: Alle Lieder in diesem Ordner und ihre Audiodateien werden ebenfalls gelöscht.';

  @override
  String get areYouSureDeleteSong => 'Sind Sie sicher, dass Sie dieses Lied löschen möchten?';

  @override
  String nfcMappingRemoved(Object nfcId) {
    return 'Dies entfernt auch die NFC-Zuordnung für: $nfcId';
  }

  @override
  String get audioFileDeleted => 'Die Audiodatei wird ebenfalls aus dem App-Speicher gelöscht.';

  @override
  String get upgradeToPremium => 'Auf Premium upgraden';

  @override
  String get freeVersionLimit => 'In der kostenlosen Version können Sie bis zu 2 Ordner mit jeweils 6 Audiodateien hinzufügen.';

  @override
  String get upgradeToUnlock => 'Upgraden Sie auf Premium, um unbegrenzte Ordner und Audiodateien freizuschalten und die Entwickler zu unterstützen!';

  @override
  String get later => 'Später';

  @override
  String get upgrade => 'Upgrade';

  @override
  String get storageDebug => '🗄️ Speicher-Debug';

  @override
  String get storageServiceStatus => 'Speicherdienststatus:';

  @override
  String initialized(Object status) {
    return 'Initialisiert: $status';
  }

  @override
  String platform(Object platform) {
    return 'Plattform: $platform';
  }

  @override
  String get storageStatistics => 'Speicherstatistiken:';

  @override
  String get iapPremiumStatus => 'IAP/Premium-Status:';

  @override
  String premiumStatus(Object status) {
    return 'Premium: $status';
  }

  @override
  String get premiumNotAvailable => 'Premium: Nicht verfügbar (keine GP-Version)';

  @override
  String get actions => 'Aktionen:';

  @override
  String get logDebugInfo => 'Debug-Info protokollieren';

  @override
  String get forceReinitialize => 'Erneutes Initialisieren erzwingen';

  @override
  String get clearAllData => 'Alle Daten löschen';

  @override
  String get logPremiumStatus => 'Premium-Status protokollieren';

  @override
  String get clearPremiumStatus => 'Premium-Status löschen';

  @override
  String get close => 'Schließen';

  @override
  String get debugInformation => '🔍 Debug-Informationen';

  @override
  String get nfcServiceStatus => 'NFC-Dienststatus:';

  @override
  String nfcAvailable(Object status) {
    return 'NFC verfügbar: $status';
  }

  @override
  String nfcScanning(Object status) {
    return 'NFC-Scan: $status';
  }

  @override
  String currentUuid(Object uuid) {
    return 'Aktuelle UUID: $uuid';
  }

  @override
  String get musicPlayerStatus => 'Musikplayer-Status:';

  @override
  String currentState(Object state) {
    return 'Aktueller Status: $state';
  }

  @override
  String isPlaying(Object status) {
    return 'Wird abgespielt: $status';
  }

  @override
  String isPaused(Object status) {
    return 'Pausiert: $status';
  }

  @override
  String currentFile(Object file) {
    return 'Aktuelle Datei: $file';
  }

  @override
  String position(Object position) {
    return 'Position: $position';
  }

  @override
  String get songsMappings => 'Lieder & Zuordnungen:';

  @override
  String totalSongs(Object count) {
    return 'Gesamtlieder: $count';
  }

  @override
  String songWithUuid(Object index, Object title, Object uuid) {
    return 'Lied $index: $title (UUID: $uuid)';
  }

  @override
  String get flavorInformation => 'Flavor-Informationen:';

  @override
  String githubRelease(Object status) {
    return 'GitHub-Version: $status';
  }

  @override
  String fdroidRelease(Object status) {
    return 'F-Droid-Version: $status';
  }

  @override
  String googlePlayRelease(Object status) {
    return 'Google Play-Version: $status';
  }

  @override
  String get testPlayerState => 'Player-Status testen';

  @override
  String get forceProcessUuid => 'UUID-Verarbeitung erzwingen';

  @override
  String get resetTutorial => 'Tutorial zurücksetzen';

  @override
  String importQuestion(Object name) {
    return '\"$name\" importieren?';
  }

  @override
  String importDescription(Object count) {
    return 'Dies wird $count Audiodateien herunterladen und einen neuen Ordner erstellen.';
  }

  @override
  String get importButton => 'Importieren';

  @override
  String get downloadingAudioFiles => 'Audiodateien werden heruntergeladen...';

  @override
  String importSuccess(Object name) {
    return '\"$name\" erfolgreich importiert';
  }

  @override
  String importFailed(Object name) {
    return 'Konnte keine Dateien aus \"$name\" importieren';
  }

  @override
  String get partialImport => 'Teilweiser Import';

  @override
  String importedFiles(Object failed, Object success) {
    return '$success Dateien importiert, aber $failed Dateien konnten nicht heruntergeladen werden:';
  }

  @override
  String get ok => 'OK';

  @override
  String failedToImport(Object error) {
    return 'Fehler beim Importieren des Ordners: $error';
  }

  @override
  String updateAvailable(Object version) {
    return 'Update v$version verfügbar';
  }

  @override
  String get newVersionAvailable => 'Eine neue Version ist auf GitHub verfügbar.';

  @override
  String get changelog => 'Änderungsprotokoll:';

  @override
  String get noChangelog => 'Kein Änderungsprotokoll verfügbar.';

  @override
  String get downloadUpdate => 'Herunterladen';

  @override
  String get latestVersion => 'Sie haben die neueste Version.';

  @override
  String updateCheckFailed(Object error) {
    return 'Fehler beim Überprüfen auf Updates: $error';
  }

  @override
  String get loadedData => '🎵 Ihre gespeicherten Lieder, Ordner und NFC-Zuordnungen wurden geladen!';

  @override
  String get failedToLoadData => '⚠️ Fehler beim Laden der gespeicherten Daten. Die App wird mit leeren Daten funktionieren.';

  @override
  String get couldNotLoadTemplates => 'Konnte Vorlagen nicht laden.';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get nfcLinkedAutomatically => '🔗 NFC-Tag automatisch verknüpft';

  @override
  String audioSelected(Object name) {
    return '📥 Audio ausgewählt: $name';
  }

  @override
  String get rejectedInvalidAudio => '❌ Abgelehnt: Die ausgewählte Datei ist keine gültige Audiodatei.';

  @override
  String get cannotSaveInvalidAudio => '❌ Kann nicht speichern: Datei ist keine gültige Audiodatei.';

  @override
  String get failedToLaunchAudioPicker => '❌ Fehler beim Starten des Audio-Auswahlprogramms';

  @override
  String get nfcTagLinked => '🔗 NFC-Tag automatisch verknüpft';

  @override
  String get storageReinitialized => 'Speicher neu initialisiert';

  @override
  String reinitializationFailed(Object error) {
    return 'Neuinitialisierung fehlgeschlagen: $error';
  }

  @override
  String get allStorageDataCleared => 'Alle Speicherdaten gelöscht';

  @override
  String clearFailed(Object error) {
    return 'Löschen fehlgeschlagen: $error';
  }

  @override
  String get storageDebugInfoLogged => 'Speicher-Debug-Info in der Konsole protokolliert';

  @override
  String get debugInfoLogged => 'Debug-Info in der Konsole protokolliert';

  @override
  String get stateTestLogged => 'Status-Test in der Konsole protokolliert';

  @override
  String nfcOperationFailed(Object error) {
    return 'NFC-Operation fehlgeschlagen: $error';
  }

  @override
  String get forceProcessedUuid => 'Aktuelle UUID erzwungen verarbeitet';

  @override
  String get tutorialReset => 'Tutorial zurückgesetzt - wird beim nächsten Neustart angezeigt';

  @override
  String failedToOpenLink(Object error) {
    return '❌ Fehler beim Öffnen des Links: $error';
  }

  @override
  String get slideToLock => 'Schieben zum Sperren';

  @override
  String get screenLocked => 'Bildschirm gesperrt';

  @override
  String get swipeUpToUnlock => 'Mit 3 Fingern nach oben wischen zum Entsperren';

  @override
  String get tutorialAddFolderTitle => 'Musiksammlungen erstellen';

  @override
  String get tutorialAddFolderDesc => 'Tippen Sie auf \"Neuen Ordner hinzufügen\", um Ordner zu erstellen und Ihre Audiodateisammlung zu organisieren.';

  @override
  String get tutorialAddSongTitle => 'Ihre Lieder hinzufügen';

  @override
  String get tutorialAddSongDesc => 'Sobald ein Ordner erstellt wurde, tippen Sie auf \"Audiodatei hinzufügen\", um Audiodateien von Ihrem Gerät auszuwählen.';

  @override
  String get tutorialAttachFileTitle => 'Audiodatei auswählen';

  @override
  String get tutorialAttachFileDesc => 'Tippen Sie auf das Büroklammer-Symbol, um eine Audiodatei von Ihrem Gerät auszuwählen.';

  @override
  String get tutorialConnectNfcTitle => 'NFC-Tag verbinden';

  @override
  String get tutorialConnectNfcDesc => 'Halten Sie einen beliebigen NFC-Tag an die Rückseite Ihres Telefons, bis es vibriert, um den Tag mit der Audiodatei für die Wiedergabe zu verbinden.';

  @override
  String get tutorialSettingsTitle => 'Einstellungen & Starter-Pakete';

  @override
  String get tutorialSettingsDesc => 'Öffnen Sie das Einstellungsmenü, um Audio-Starterpakete und andere Optionen zu finden.';

  @override
  String get limitReached => 'Limit erreicht';

  @override
  String get folderLimitReached => 'Sie haben das Limit von 2 Ordnern erreicht. Um mehr hinzuzufügen, aktualisieren Sie bitte auf die Premium-Version.';

  @override
  String get songLimitReached => 'Sie haben das Limit von 6 Liedern pro Ordner erreicht. Um mehr hinzuzufügen, aktualisieren Sie bitte auf die Premium-Version.';

  @override
  String get themeColor => 'Themenfarbe';

  @override
  String lastDetected(Object uuid) {
    return 'Zuletzt erkannt: $uuid';
  }

  @override
  String assignedNfc(Object id) {
    return 'Zugewiesener NFC: $id...';
  }

  @override
  String get edit => 'Bearbeiten';

  @override
  String get connected => 'Verbunden';

  @override
  String get nfcScanningStarted => 'NFC-Scan gestartet';

  @override
  String get nfcScanningStopped => 'NFC-Scan gestoppt';

  @override
  String get stopNfc => 'NFC stoppen';

  @override
  String get startNfc => 'NFC starten';

  @override
  String storageError(Object error, Object operation) {
    return 'Speicherfehler: Fehler bei $operation. Fehler: $error';
  }

  @override
  String get white => 'Weiß';

  @override
  String get cappuccino => 'Cappuccino';

  @override
  String get black => 'Schwarz';

  @override
  String get needNfcTagsTitle => 'Ein paar Extras gefällig?';

  @override
  String get songActions => 'Lied-Aktionen';

  @override
  String get moveToFolder => 'In Ordner verschieben...';

  @override
  String get copyToFolder => 'In Ordner kopieren...';

  @override
  String get moveSongToFolder => 'Lied in Ordner verschieben';

  @override
  String get copySongToFolder => 'Lied in Ordner kopieren';

  @override
  String songMovedToFolder(Object folderName) {
    return 'Lied in \"$folderName\" verschoben';
  }

  @override
  String songCopiedToFolder(Object folderName) {
    return 'Lied in \"$folderName\" kopiert';
  }

  @override
  String get nfcConflictDetected => 'NFC-Konflikt erkannt';

  @override
  String get nfcConflictDescription => 'Der Zielordner enthält bereits ein Lied, das mit demselben NFC-Tag verbunden ist.';

  @override
  String nfcTagId(Object nfcId) {
    return 'NFC-Tag: $nfcId...';
  }

  @override
  String get existingSongInFolder => 'Vorhandenes Lied im Ordner:';

  @override
  String get whatWouldYouLikeToDo => 'Was möchten Sie tun?';

  @override
  String get moveWithoutNfc => 'Verschieben/Kopieren ohne NFC';

  @override
  String get replaceNfcConnection => 'NFC-Verbindung ersetzen';

  @override
  String get showAudioControlsOnLockscreen => 'Audiosteuerungen auf Sperrbildschirm anzeigen';

  @override
  String get connectNfc => 'NFC verbinden';

  @override
  String get disconnectNfc => 'NFC trennen';

  @override
  String get shufflePlayback => 'Zufällig';

  @override
  String get loopPlaylist => 'Playlist wiederholen';

  @override
  String get nfcTagMode => 'Tag-Verhalten';

  @override
  String get nfcTagModeToggle => 'Play/Pause';

  @override
  String get nfcTagModeToggleDescription => 'Jeder Scan wechselt zwischen Abspielen und Pause.';

  @override
  String get nfcTagModeNextTrack => 'Nächster Titel';

  @override
  String get nfcTagModeNextTrackDescription => 'Jeder Scan spielt den nächsten Titel. Ein Song-Tag startet den Song von vorn.';

  @override
  String get nfcTagModePlayWhilePresent => 'Abspielen solange Tag aufliegt';

  @override
  String get nfcTagModePlayWhilePresentDescription => 'Tag auflegen spielt ab, Tag entfernen pausiert.';

  @override
  String get folderHasNoSongs => 'Ordner hat keine Songs zum Abspielen';

  @override
  String get nfcAlreadyConnectedToFolder => 'Dieser NFC-Tag ist bereits mit einem Ordner verbunden:';

  @override
  String get nfcAlreadyConnectedToSongInFolder => 'Dieser NFC-Tag ist bereits mit einem Song in diesem Ordner verbunden:';

  @override
  String filesAdded(Object count) {
    return '$count Audiodateien hinzugefügt';
  }

  @override
  String get scanNfcForFolder => 'NFC-Tag für Ordner scannen';

  @override
  String get holdNfcTagNearDevice => 'Halten Sie einen NFC-Tag an Ihr Gerät, um ihn mit diesem Ordner zu verbinden.';

  @override
  String get folderNfcConnected => 'NFC-Tag mit Ordner verbunden';

  @override
  String get sleepTimer => 'Schlaf-Timer';

  @override
  String get sleepTimerDuration => 'Dauer';

  @override
  String sleepTimerMinutes(Object minutes) {
    return '$minutes Min.';
  }

  @override
  String get autoSleepTimer => 'Automatisch aktivieren';

  @override
  String get autoSleepTimerDescription => 'Schlaf-Timer bei Wiedergabe automatisch starten';

  @override
  String get restrictToHours => 'Nur zu bestimmten Uhrzeiten';

  @override
  String get sleepTimerFrom => 'Von';

  @override
  String get sleepTimerTo => 'Bis';

  @override
  String sleepTimerRemaining(Object time) {
    return 'Schlaf: $time';
  }

  @override
  String get sleepTimerCancelled => 'Schlaf-Timer abgebrochen';

  @override
  String get quickConnectTagMode => 'Schnellverbindung Tag-Modus';

  @override
  String get quickConnectSelectFirst => 'Bitte zuerst eine Audiodatei oder einen Ordner auswählen';

  @override
  String get addSubfolder => 'Unterordner hinzufügen';

  @override
  String get noSubfoldersYet => 'Noch keine Unterordner. Füge einen hinzu!';

  @override
  String deleteGroupWarning(int subCount, int songCount) {
    return 'Dies löscht $subCount Unterordner und $songCount Songs.';
  }

  @override
  String get convertToGroup => 'In Gruppe umwandeln';

  @override
  String get convertToGroupDescription => 'Deine Songs werden in einen neuen Unterordner verschoben. Der Ordner wird zur Gruppe, der du weitere Unterordner hinzufügen kannst.';

  @override
  String get subfolderName => 'Unterordner-Name';

  @override
  String get convert => 'Umwandeln';

  @override
  String get play => 'Abspielen';

  @override
  String get pause => 'Pause';

  @override
  String get moreActions => 'Weitere Aktionen';

  @override
  String get done => 'Fertig';

  @override
  String get quickConnectHint => 'Tippe auf eine Audiodatei oder einen Ordner und halte dann einen NFC-Tag an dein Handy.';

  @override
  String quickConnectHoldTag(String name) {
    return 'Halte jetzt einen NFC-Tag an dein Handy, um \"$name\" zu verbinden.';
  }

  @override
  String audioFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Audiodateien',
      one: '1 Audiodatei',
      zero: 'Keine Audiodateien',
    );
    return '$_temp0';
  }

  @override
  String subfolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Unterordner',
      one: '1 Unterordner',
    );
    return '$_temp0';
  }

  @override
  String get emptyStateTitle => 'Lass uns dein Radio einrichten';

  @override
  String get figuresSection => 'Figuren';

  @override
  String get couldNotLoadFigures => 'Figuren konnten nicht geladen werden';

  @override
  String get figureFree => 'Gratis';

  @override
  String get figuresShowAll => 'Alle anzeigen';

  @override
  String get aboutSection => 'Über';

  @override
  String get backupSection => 'Sicherung';

  @override
  String get exportBackup => 'Daten exportieren';

  @override
  String get exportBackupDescription => 'Audiodateien und Einstellungen als ZIP-Datei speichern';

  @override
  String get importBackup => 'Daten importieren';

  @override
  String get importBackupDescription => 'Audiodateien und Ordner aus einer ZIP-Datei hinzufügen';

  @override
  String get creatingBackup => 'Sicherung wird erstellt...';

  @override
  String get restoringBackup => 'Sicherung wird importiert...';

  @override
  String exportBackupSuccess(String location) {
    return 'Sicherung gespeichert: $location';
  }

  @override
  String exportBackupFailed(String error) {
    return 'Export fehlgeschlagen: $error';
  }

  @override
  String get importBackupTitle => 'Sicherung importieren?';

  @override
  String get importBackupWarning => 'Die Ordner und Audiodateien der Sicherung werden zu deinen vorhandenen Daten hinzugefügt. Es wird nichts gelöscht. Bereits verbundene NFC-Tags bleiben bei deinen vorhandenen Ordnern und Audiodateien und werden nicht mit den importierten verbunden.';

  @override
  String importBackupSuccess(int folders, int songs) {
    return '$folders Ordner und $songs Audiodateien importiert';
  }

  @override
  String importBackupTagsUnlinked(int count) {
    return '$count NFC-Tags waren bereits in Verwendung und wurden nicht verbunden';
  }

  @override
  String importBackupLimitReached(int folders, int songs) {
    return 'Limit der kostenlosen Version erreicht: $folders Ordner und $songs Audiodateien wurden nicht importiert';
  }

  @override
  String importBackupFailed(String error) {
    return 'Import fehlgeschlagen: $error';
  }

  @override
  String get invalidBackupFile => 'Die ausgewählte Datei ist keine gültige NFC-Radio-Sicherung.';

  @override
  String get exportPremiumRequired => 'Der Datenexport ist eine Premium-Funktion. Upgrade auf Premium, um alle Audiodateien und Einstellungen zu exportieren.';

  @override
  String get exportSelectTitle => 'Was möchtest du exportieren?';

  @override
  String get exportEverything => 'Alles';

  @override
  String get exportEverythingDescription => 'Alle Ordner, Audiodateien und Einstellungen';

  @override
  String get exportButton => 'Exportieren';

  @override
  String get nearbyShareSection => 'Teilen in der Nähe';

  @override
  String get nearbySend => 'Senden';

  @override
  String get nearbySendDescription => 'Ordner und Audiodateien an ein Gerät in der Nähe senden';

  @override
  String get nearbyReceive => 'Empfangen';

  @override
  String get nearbyReceiveDescription => 'Dieses Gerät für Sender in der Nähe sichtbar machen';

  @override
  String get nearbySendToDevice => 'An Gerät in der Nähe senden';

  @override
  String get nearbySendTitle => 'Senden';

  @override
  String get nearbySelectContent => 'Was möchtest du senden?';

  @override
  String get nearbySelectHint => 'Ordner werden mit Unterordnern, NFC-Tags und Einstellungen gesendet.';

  @override
  String nearbySelectionSummary(int folders, int songs) {
    return '$folders Ordner, $songs einzelne Audiodateien';
  }

  @override
  String nearbyFolderContent(int count) {
    return '$count Audiodateien';
  }

  @override
  String get nearbyNext => 'Weiter';

  @override
  String get nearbyChooseDevice => 'Gerät auswählen';

  @override
  String get nearbySearching => 'Suche nach Geräten in der Nähe…';

  @override
  String get nearbySearchHint => 'Öffne auf dem anderen Gerät NFC Radio und wähle Einstellungen → Teilen in der Nähe → Empfangen.';

  @override
  String get nearbyViaWifi => 'WLAN';

  @override
  String get nearbyViaWifiDirect => 'Wi-Fi Direct';

  @override
  String get nearbyWifiOff => 'WLAN ist aus. Schalte es ein, um Geräte in der Nähe zu finden.';

  @override
  String get nearbyTurnOnWifi => 'Einschalten';

  @override
  String get nearbyWifiDirectUnsupported => 'Wi-Fi Direct benötigt Android 13 oder neuer. Beide Geräte müssen im selben WLAN sein.';

  @override
  String get nearbyWifiDirectNoPermission => 'Ohne die Berechtigung werden nur Geräte im selben WLAN gefunden.';

  @override
  String get nearbyGrantPermission => 'Erlauben';

  @override
  String get nearbyWifiDirectFailed => 'Wi-Fi Direct konnte nicht gestartet werden. Geräte im selben WLAN werden weiterhin gefunden.';

  @override
  String get nearbyPermissionTitle => 'Ohne WLAN-Netzwerk teilen';

  @override
  String get nearbyPermissionText => 'Um ohne gemeinsames WLAN zu teilen, nutzt NFC Radio Wi-Fi Direct. Android verlangt dafür die Berechtigung „Geräte in der Nähe“. NFC Radio verwendet deinen Standort nicht.';

  @override
  String get nearbyNotNow => 'Nicht jetzt';

  @override
  String get nearbyContinue => 'Weiter';

  @override
  String get nearbyPreparing => 'Wird vorbereitet…';

  @override
  String nearbyConnecting(String device) {
    return 'Verbinde mit $device…';
  }

  @override
  String nearbyConnectingWifiDirect(String device) {
    return 'Verbinde per Wi-Fi Direct mit $device…';
  }

  @override
  String nearbyWaitingForAccept(String device) {
    return 'Warte, bis $device annimmt…';
  }

  @override
  String get nearbyVerificationCode => 'Bestätigungscode';

  @override
  String get nearbyCompareCode => 'Prüfe, ob das andere Gerät denselben Code anzeigt.';

  @override
  String nearbySending(String device) {
    return 'Sende an $device…';
  }

  @override
  String nearbyProgress(String done, String total) {
    return '$done von $total';
  }

  @override
  String get nearbySent => 'Gesendet';

  @override
  String get nearbySendFailed => 'Senden fehlgeschlagen';

  @override
  String get nearbyReceiveFailed => 'Empfangen fehlgeschlagen';

  @override
  String nearbyResultMerged(int count, String folder) {
    return '$count Audiodateien zu „$folder“ hinzugefügt';
  }

  @override
  String nearbyResultDuplicates(int count) {
    return '$count Audiodateien waren bereits im Ordner';
  }

  @override
  String get nearbyErrorDeclined => 'Das andere Gerät hat abgelehnt.';

  @override
  String get nearbyErrorBusy => 'Das andere Gerät ist mit einer anderen Übertragung beschäftigt.';

  @override
  String get nearbyErrorTimeout => 'Keine Antwort vom anderen Gerät.';

  @override
  String get nearbyErrorVersion => 'Das andere Gerät nutzt eine inkompatible Version von NFC Radio. Bitte aktualisiere beide Apps.';

  @override
  String get nearbyErrorTooLarge => 'Die Freigabe ist zu groß.';

  @override
  String get nearbyErrorNoSpace => 'Nicht genug freier Speicher auf dem empfangenden Gerät.';

  @override
  String get nearbyErrorConnect => 'Verbindung zum anderen Gerät fehlgeschlagen.';

  @override
  String get nearbyErrorTransfer => 'Die Übertragung wurde unterbrochen.';

  @override
  String get nearbyErrorImport => 'Die empfangenen Daten konnten nicht importiert werden.';

  @override
  String get nearbyErrorCancelled => 'Die Übertragung wurde abgebrochen.';

  @override
  String get nearbyReceiveTitle => 'Empfangen';

  @override
  String nearbyVisibleAs(String name) {
    return 'Sichtbar als $name';
  }

  @override
  String get nearbyRename => 'Gerätenamen ändern';

  @override
  String get nearbyDeviceName => 'Gerätename';

  @override
  String get nearbyWaitingForSender => 'Warte auf einen Sender…';

  @override
  String get nearbyReceiveHint => 'Öffne auf dem anderen Gerät NFC Radio, wähle Einstellungen → Teilen in der Nähe → Senden und wähle dieses Gerät.';

  @override
  String get nearbyLanVisible => 'Im WLAN sichtbar';

  @override
  String get nearbyLanNotVisible => 'Im WLAN nicht sichtbar';

  @override
  String get nearbyWifiDirectActive => 'Per Wi-Fi Direct sichtbar';

  @override
  String get nearbyVisibilityEnded => 'Dieses Gerät ist nicht mehr sichtbar.';

  @override
  String get nearbyBeVisibleAgain => 'Wieder sichtbar werden';

  @override
  String nearbyReceiving(String device) {
    return 'Empfange von $device…';
  }

  @override
  String get nearbyImporting => 'Wird importiert…';

  @override
  String get nearbyReceived => 'Empfangen';

  @override
  String nearbyOfferTitle(String device) {
    return '$device möchte dir senden';
  }

  @override
  String nearbyOfferStats(int songs, int tags, String size) {
    return '$songs Audiodateien, $tags NFC-Tags, $size';
  }

  @override
  String nearbyOfferMore(int count) {
    return 'und $count weitere';
  }

  @override
  String get nearbyOfferTagNote => 'NFC-Tags, die auf diesem Gerät schon verwendet werden, behalten ihre bisherige Verbindung.';

  @override
  String get nearbyImportAsNewFolder => 'Als neuen Ordner importieren';

  @override
  String get nearbyAddToFolder => 'Zu bestehendem Ordner hinzufügen';

  @override
  String nearbyOfferLimitPreview(int folders, int songs) {
    return 'Kostenlose Version: $folders Ordner und $songs Audiodateien werden nicht importiert.';
  }

  @override
  String get nearbyAccept => 'Annehmen';

  @override
  String get nearbyDecline => 'Ablehnen';

  @override
  String get nearbySharedSongsFolder => 'Geteilte Audiodateien';

  @override
  String nearbyOfferMergeLimitPreview(int songs) {
    return 'Kostenlose Version: bis zu $songs Audiodateien werden nicht hinzugefügt.';
  }

  @override
  String get nearbyTrustedDevice => 'Vertrautes Gerät';

  @override
  String get nearbyTrustedNoCode => 'Du hast mit diesem Gerät schon geteilt. Kein Code-Vergleich nötig.';

  @override
  String get nearbyIdentityChanged => 'Dieses Gerät hat eine andere Identität als beim letzten Teilen, z. B. nach einer Neuinstallation von NFC Radio. Vergleiche den Code sorgfältig.';

  @override
  String get nearbyTrustedDevicesTitle => 'Vertraute Geräte';

  @override
  String get nearbyTrustedDevicesEmpty => 'Noch keine vertrauten Geräte. Geräte werden nach erfolgreichem Teilen gemerkt.';

  @override
  String get nearbyTrustedDevicesHint => 'Beim Teilen mit diesen Geräten ist kein Code-Vergleich nötig. Jede Freigabe muss trotzdem angenommen werden.';

  @override
  String get nearbyForget => 'Vergessen';

  @override
  String get audiobookChaptersTitle => 'Kapitel gefunden';

  @override
  String audiobookChaptersMessage(Object count, Object title) {
    return '„$title“ hat $count Kapitel. Jedes Kapitel als eigene Audiodatei hinzufügen?';
  }

  @override
  String get keepAsOneFile => 'Als eine Datei behalten';

  @override
  String get splitIntoChapters => 'In Kapitel aufteilen';

  @override
  String get splittingChapters => 'Wird in Kapitel aufgeteilt…';

  @override
  String get splitChaptersFailed => 'Die Datei konnte nicht in Kapitel aufgeteilt werden. Sie wurde als eine Datei hinzugefügt.';
}
