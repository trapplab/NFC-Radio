// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get appTitle => 'NFC Radio';

  @override
  String get appVersion => 'Versione dell\'applicazione';

  @override
  String get settingsTitle => 'Impostazioni';

  @override
  String get audioPacksTitle => 'Pacchetti audio';

  @override
  String get audioStarterPacks => 'Pacchetti audio di avvio';

  @override
  String get browseAudioOnly => 'Sfoglia solo file audio';

  @override
  String get filterAudio => 'Filtro: audio/*';

  @override
  String get filterAll => 'Filtro: */*';

  @override
  String get useKioskMode => 'Usa modalità chiosco';

  @override
  String get requiresSystemAlertPermission => 'Richiede il permesso SYSTEM_ALERT_WINDOW';

  @override
  String get nfcNotAvailable => 'NFC non è disponibile su questo dispositivo.';

  @override
  String get readyToScanNfc => 'Pronto per scansionare tag NFC';

  @override
  String get scanningForNfc => 'Scansione di tag NFC...';

  @override
  String get scanningPaused => 'Scansione in pausa';

  @override
  String get startScanning => 'Avvia scansione';

  @override
  String get stopScanning => 'Ferma scansione';

  @override
  String get noFoldersYet => 'Nessuna cartella ancora. Crea una cartella per organizzare le tue canzoni!';

  @override
  String get addNewFolder => 'Aggiungi nuova cartella';

  @override
  String get addAudioFile => 'Aggiungi file audio';

  @override
  String get addMultipleAudioFiles => 'Aggiungi multipli';

  @override
  String get addNewSong => 'Aggiungi nuova canzone';

  @override
  String get editSong => 'Modifica canzone';

  @override
  String get playbackOptions => 'Opzioni di riproduzione';

  @override
  String get loopPlayback => 'Riproduzione in loop';

  @override
  String get rememberPosition => 'Ricorda posizione';

  @override
  String get nfcConfiguration => 'Configurazione NFC';

  @override
  String get nfcAssignedReady => 'NFC è assegnato e pronto';

  @override
  String get waitingForNfc => 'In attesa di tag NFC...';

  @override
  String newNfcDetected(Object nfcId) {
    return 'Nuovo NFC rilevato: $nfcId...';
  }

  @override
  String get useThisNfc => 'Usa questo NFC';

  @override
  String get nfcTagAlreadyConnected => 'Tag NFC già connesso';

  @override
  String get nfcAlreadyConnectedTo => 'Questo tag NFC è già connesso a:';

  @override
  String get replaceConnectionQuestion => 'Vuoi sostituire la connessione?';

  @override
  String get keepExisting => 'Mantieni esistente';

  @override
  String get replaceConnection => 'Sostituisci connessione';

  @override
  String get cancel => 'Annulla';

  @override
  String get create => 'Crea';

  @override
  String get save => 'Salva';

  @override
  String get delete => 'Elimina';

  @override
  String get deleteAll => 'Elimina tutto';

  @override
  String get editFolder => 'Modifica cartella';

  @override
  String get deleteFolder => 'Elimina cartella';

  @override
  String get deleteSong => 'Elimina canzone';

  @override
  String get folderName => 'Nome cartella';

  @override
  String get audioSource => 'Sorgente audio';

  @override
  String get title => 'Titolo';

  @override
  String get areYouSureDeleteFolder => 'Sei sicuro di voler eliminare questa cartella?';

  @override
  String songsInFolder(Object count) {
    return 'Canzoni nella cartella: $count';
  }

  @override
  String get noteDeleteSongs => 'Nota: Tutte le canzoni in questa cartella e i loro file audio verranno eliminati.';

  @override
  String get areYouSureDeleteSong => 'Sei sicuro di voler eliminare questa canzone?';

  @override
  String nfcMappingRemoved(Object nfcId) {
    return 'Questo rimuoverà anche la mappatura NFC per: $nfcId';
  }

  @override
  String get audioFileDeleted => 'Il file audio verrà eliminato anche dallo storage dell\'app.';

  @override
  String get upgradeToPremium => 'Passa a Premium';

  @override
  String get freeVersionLimit => 'Nella versione gratuita puoi aggiungere fino a 2 cartelle con 6 file audio ciascuna.';

  @override
  String get upgradeToUnlock => 'Passa a Premium per sbloccare cartelle e file audio illimitati e supportare gli sviluppatori!';

  @override
  String get later => 'Più tardi';

  @override
  String get upgrade => 'Aggiorna';

  @override
  String get storageDebug => '🗄️ Debug storage';

  @override
  String get storageServiceStatus => 'Stato del servizio di storage:';

  @override
  String initialized(Object status) {
    return 'Inizializzato: $status';
  }

  @override
  String platform(Object platform) {
    return 'Piattaforma: $platform';
  }

  @override
  String get storageStatistics => 'Statistiche di storage:';

  @override
  String get iapPremiumStatus => 'Stato IAP/Premium:';

  @override
  String premiumStatus(Object status) {
    return 'Premium: $status';
  }

  @override
  String get premiumNotAvailable => 'Premium: Non disponibile (versione non GP)';

  @override
  String get actions => 'Azioni:';

  @override
  String get logDebugInfo => 'Registra info di debug';

  @override
  String get forceReinitialize => 'Forza reinizializzazione';

  @override
  String get clearAllData => 'Cancella tutti i dati';

  @override
  String get logPremiumStatus => 'Registra stato premium';

  @override
  String get clearPremiumStatus => 'Cancella stato premium';

  @override
  String get close => 'Chiudi';

  @override
  String get debugInformation => '🔍 Informazioni di debug';

  @override
  String get nfcServiceStatus => 'Stato del servizio NFC:';

  @override
  String nfcAvailable(Object status) {
    return 'NFC disponibile: $status';
  }

  @override
  String nfcScanning(Object status) {
    return 'Scansione NFC: $status';
  }

  @override
  String currentUuid(Object uuid) {
    return 'UUID corrente: $uuid';
  }

  @override
  String get musicPlayerStatus => 'Stato del lettore musicale:';

  @override
  String currentState(Object state) {
    return 'Stato corrente: $state';
  }

  @override
  String isPlaying(Object status) {
    return 'In riproduzione: $status';
  }

  @override
  String isPaused(Object status) {
    return 'In pausa: $status';
  }

  @override
  String currentFile(Object file) {
    return 'File corrente: $file';
  }

  @override
  String position(Object position) {
    return 'Posizione: $position';
  }

  @override
  String get songsMappings => 'Canzoni e mappature:';

  @override
  String totalSongs(Object count) {
    return 'Totale canzoni: $count';
  }

  @override
  String songWithUuid(Object index, Object title, Object uuid) {
    return 'Canzone $index: $title (UUID: $uuid)';
  }

  @override
  String get flavorInformation => 'Informazioni sulla versione:';

  @override
  String githubRelease(Object status) {
    return 'Versione GitHub: $status';
  }

  @override
  String fdroidRelease(Object status) {
    return 'Versione F-Droid: $status';
  }

  @override
  String googlePlayRelease(Object status) {
    return 'Versione Google Play: $status';
  }

  @override
  String get testPlayerState => 'Testa stato del lettore';

  @override
  String get forceProcessUuid => 'Forza elaborazione UUID';

  @override
  String get resetTutorial => 'Reimposta tutorial';

  @override
  String importQuestion(Object name) {
    return 'Importare \"$name\"?';
  }

  @override
  String importDescription(Object count) {
    return 'Questo scaricherà $count file audio e creerà una nuova cartella.';
  }

  @override
  String get importButton => 'Importa';

  @override
  String get downloadingAudioFiles => 'Scaricamento file audio...';

  @override
  String importSuccess(Object name) {
    return '\"$name\" importato con successo';
  }

  @override
  String importFailed(Object name) {
    return 'Impossibile importare file da \"$name\"';
  }

  @override
  String get partialImport => 'Importazione parziale';

  @override
  String importedFiles(Object failed, Object success) {
    return 'Importati $success file, ma $failed file non sono stati scaricati:';
  }

  @override
  String get ok => 'OK';

  @override
  String failedToImport(Object error) {
    return 'Impossibile importare la cartella: $error';
  }

  @override
  String updateAvailable(Object version) {
    return 'Aggiornamento v$version disponibile';
  }

  @override
  String get newVersionAvailable => 'Una nuova versione è disponibile su GitHub.';

  @override
  String get changelog => 'Changelog:';

  @override
  String get noChangelog => 'Nessun changelog fornito.';

  @override
  String get downloadUpdate => 'Scarica';

  @override
  String get latestVersion => 'Hai l\'ultima versione.';

  @override
  String updateCheckFailed(Object error) {
    return 'Errore nel controllo degli aggiornamenti: $error';
  }

  @override
  String get loadedData => '🎵 Caricate le tue canzoni, cartelle e mappature NFC salvate!';

  @override
  String get failedToLoadData => '⚠️ Impossibile caricare i dati salvati. L\'app funzionerà con dati vuoti.';

  @override
  String get couldNotLoadTemplates => 'Impossibile caricare i modelli.';

  @override
  String get retry => 'Riprova';

  @override
  String get nfcLinkedAutomatically => '🔗 Tag NFC collegato automaticamente';

  @override
  String audioSelected(Object name) {
    return '📥 Audio selezionato: $name';
  }

  @override
  String get rejectedInvalidAudio => '❌ Rifiutato: Il file selezionato non è un file audio valido.';

  @override
  String get cannotSaveInvalidAudio => '❌ Impossibile salvare: Il file non è un file audio valido.';

  @override
  String get failedToLaunchAudioPicker => '❌ Impossibile avviare il selettore audio';

  @override
  String get nfcTagLinked => '🔗 Tag NFC collegato automaticamente';

  @override
  String get storageReinitialized => 'Storage reinizializzato';

  @override
  String reinitializationFailed(Object error) {
    return 'Reinizializzazione fallita: $error';
  }

  @override
  String get allStorageDataCleared => 'Tutti i dati di storage cancellati';

  @override
  String clearFailed(Object error) {
    return 'Cancellazione fallita: $error';
  }

  @override
  String get storageDebugInfoLogged => 'Info di debug del storage registrate nella console';

  @override
  String get debugInfoLogged => 'Info di debug registrate nella console';

  @override
  String get stateTestLogged => 'Test di stato registrato nella console';

  @override
  String nfcOperationFailed(Object error) {
    return 'Operazione NFC fallita: $error';
  }

  @override
  String get forceProcessedUuid => 'UUID corrente elaborato forzatamente';

  @override
  String get tutorialReset => 'Tutorial reimpostato - verrà mostrato al prossimo riavvio';

  @override
  String failedToOpenLink(Object error) {
    return '❌ Impossibile aprire il link: $error';
  }

  @override
  String get slideToLock => 'Scorri per bloccare';

  @override
  String get screenLocked => 'Schermo bloccato';

  @override
  String get swipeUpToUnlock => 'Scorri con 3 dita verso l\'alto per sbloccare';

  @override
  String get tutorialAddFolderTitle => 'Crea collezioni musicali';

  @override
  String get tutorialAddFolderDesc => 'Tocca \"Aggiungi nuova cartella\" per creare cartelle e organizzare la tua collezione di file audio.';

  @override
  String get tutorialAddSongTitle => 'Aggiungi le tue canzoni';

  @override
  String get tutorialAddSongDesc => 'Una volta creata una cartella, tocca \"Aggiungi file audio\" per selezionare i file audio dal tuo dispositivo.';

  @override
  String get tutorialAttachFileTitle => 'Seleziona file audio';

  @override
  String get tutorialAttachFileDesc => 'Tocca l\'icona della graffetta per selezionare un file audio dal tuo dispositivo.';

  @override
  String get tutorialConnectNfcTitle => 'Collega tag NFC';

  @override
  String get tutorialConnectNfcDesc => 'Avvicina un qualsiasi tag NFC al retro del tuo telefono finché non vibra per collegare il tag al file audio per la riproduzione.';

  @override
  String get tutorialSettingsTitle => 'Impostazioni e pacchetti di avvio';

  @override
  String get tutorialSettingsDesc => 'Apri il menu delle impostazioni per trovare i pacchetti audio di avvio e altre opzioni.';

  @override
  String get limitReached => 'Limite raggiunto';

  @override
  String get folderLimitReached => 'Hai raggiunto il limite di 2 cartelle. Per aggiungerne altre, esegui l\'upgrade alla versione premium.';

  @override
  String get songLimitReached => 'Hai raggiunto il limite di 6 brani per cartella. Per aggiungerne altri, esegui l\'upgrade alla versione premium.';

  @override
  String get themeColor => 'Colore del tema';

  @override
  String lastDetected(Object uuid) {
    return 'Ultimo rilevato: $uuid';
  }

  @override
  String assignedNfc(Object id) {
    return 'NFC assegnato: $id...';
  }

  @override
  String get edit => 'Modifica';

  @override
  String get connected => 'Connesso';

  @override
  String get nfcScanningStarted => 'Scansione NFC avviata';

  @override
  String get nfcScanningStopped => 'Scansione NFC interrotta';

  @override
  String get stopNfc => 'Ferma NFC';

  @override
  String get startNfc => 'Avvia NFC';

  @override
  String storageError(Object error, Object operation) {
    return 'Errore di archiviazione: Impossibile $operation. Errore: $error';
  }

  @override
  String get white => 'Bianco';

  @override
  String get cappuccino => 'Cappuccino';

  @override
  String get black => 'Nero';

  @override
  String get needNfcTagsTitle => 'Vuoi qualche extra?';

  @override
  String get songActions => 'Azioni canzone';

  @override
  String get moveToFolder => 'Sposta nella cartella...';

  @override
  String get copyToFolder => 'Copia nella cartella...';

  @override
  String get moveSongToFolder => 'Sposta canzone nella cartella';

  @override
  String get copySongToFolder => 'Copia canzone nella cartella';

  @override
  String songMovedToFolder(Object folderName) {
    return 'Canzone spostata in \"$folderName\"';
  }

  @override
  String songCopiedToFolder(Object folderName) {
    return 'Canzone copiata in \"$folderName\"';
  }

  @override
  String get nfcConflictDetected => 'Conflitto NFC rilevato';

  @override
  String get nfcConflictDescription => 'La cartella di destinazione contiene già una canzone collegata alla stessa etichetta NFC.';

  @override
  String nfcTagId(Object nfcId) {
    return 'Etichetta NFC: $nfcId...';
  }

  @override
  String get existingSongInFolder => 'Canzone esistente nella cartella:';

  @override
  String get whatWouldYouLikeToDo => 'Cosa vorresti fare?';

  @override
  String get moveWithoutNfc => 'Sposta/Copia senza NFC';

  @override
  String get replaceNfcConnection => 'Sostituisci connessione NFC';

  @override
  String get showAudioControlsOnLockscreen => 'Mostra controlli audio sulla schermata di blocco';

  @override
  String get connectNfc => 'Connetti NFC';

  @override
  String get disconnectNfc => 'Disconnetti NFC';

  @override
  String get shufflePlayback => 'Casuale';

  @override
  String get loopPlaylist => 'Ripeti playlist';

  @override
  String get nfcTagMode => 'Azione del tag';

  @override
  String get nfcTagModeToggle => 'Riproduci/pausa';

  @override
  String get nfcTagModeToggleDescription => 'Ogni scansione alterna riproduzione e pausa.';

  @override
  String get nfcTagModeNextTrack => 'Brano successivo';

  @override
  String get nfcTagModeNextTrackDescription => 'Ogni scansione riproduce il brano successivo. Il tag di un brano lo riavvia dall\'inizio.';

  @override
  String get nfcTagModePlayWhilePresent => 'Riproduci finché il tag è appoggiato';

  @override
  String get nfcTagModePlayWhilePresentDescription => 'Appoggiare il tag avvia la riproduzione, rimuoverlo la mette in pausa.';

  @override
  String get folderHasNoSongs => 'La cartella non ha brani da riprodurre';

  @override
  String get nfcAlreadyConnectedToFolder => 'Questo tag NFC è già collegato alla cartella:';

  @override
  String get nfcAlreadyConnectedToSongInFolder => 'Questo tag NFC è già collegato a un brano in questa cartella:';

  @override
  String filesAdded(Object count) {
    return '$count file audio aggiunti';
  }

  @override
  String get scanNfcForFolder => 'Scansiona tag NFC per la cartella';

  @override
  String get holdNfcTagNearDevice => 'Avvicina un tag NFC al dispositivo per collegarlo a questa cartella.';

  @override
  String get folderNfcConnected => 'Tag NFC collegato alla cartella';

  @override
  String get sleepTimer => 'Timer del sonno';

  @override
  String get sleepTimerDuration => 'Durata';

  @override
  String sleepTimerMinutes(Object minutes) {
    return '$minutes min';
  }

  @override
  String get autoSleepTimer => 'Attiva automaticamente';

  @override
  String get autoSleepTimerDescription => 'Avvia automaticamente il timer del sonno alla riproduzione';

  @override
  String get restrictToHours => 'Solo durante determinate ore';

  @override
  String get sleepTimerFrom => 'Da';

  @override
  String get sleepTimerTo => 'A';

  @override
  String sleepTimerRemaining(Object time) {
    return 'Sonno: $time';
  }

  @override
  String get sleepTimerCancelled => 'Timer del sonno annullato';

  @override
  String get quickConnectTagMode => 'Modalità Connessione Rapida Tag';

  @override
  String get quickConnectSelectFirst => 'Seleziona prima un file audio o una cartella';

  @override
  String get addSubfolder => 'Aggiungi sottocartella';

  @override
  String get noSubfoldersYet => 'Nessuna sottocartella ancora. Aggiungine una!';

  @override
  String deleteGroupWarning(int subCount, int songCount) {
    return 'Verranno eliminate $subCount sottocartella/e e $songCount canzone/i.';
  }

  @override
  String get convertToGroup => 'Converti in gruppo';

  @override
  String get convertToGroupDescription => 'Le tue canzoni saranno spostate in una nuova sottocartella. La cartella diventa un gruppo a cui puoi aggiungere altre sottocartelle.';

  @override
  String get subfolderName => 'Nome sottocartella';

  @override
  String get convert => 'Converti';

  @override
  String get play => 'Riproduci';

  @override
  String get pause => 'Pausa';

  @override
  String get moreActions => 'Altre azioni';

  @override
  String get done => 'Fatto';

  @override
  String get quickConnectHint => 'Tocca un file audio o una cartella, poi avvicina un tag NFC al telefono.';

  @override
  String quickConnectHoldTag(String name) {
    return 'Ora avvicina un tag NFC al telefono per collegare \"$name\".';
  }

  @override
  String audioFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file audio',
      one: '1 file audio',
      zero: 'Nessun file audio',
    );
    return '$_temp0';
  }

  @override
  String subfolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sottocartelle',
      one: '1 sottocartella',
    );
    return '$_temp0';
  }

  @override
  String get emptyStateTitle => 'Creiamo la tua radio';

  @override
  String get figuresSection => 'Personaggi';

  @override
  String get couldNotLoadFigures => 'Impossibile caricare i personaggi';

  @override
  String get figureFree => 'Gratis';

  @override
  String get figuresShowAll => 'Mostra tutti';

  @override
  String get aboutSection => 'Informazioni';

  @override
  String get backupSection => 'Backup';

  @override
  String get exportBackup => 'Esporta dati';

  @override
  String get exportBackupDescription => 'Salva file audio e impostazioni in un file ZIP';

  @override
  String get importBackup => 'Importa dati';

  @override
  String get importBackupDescription => 'Aggiungi file audio e cartelle da un file ZIP';

  @override
  String get creatingBackup => 'Creazione del backup...';

  @override
  String get restoringBackup => 'Importazione del backup...';

  @override
  String exportBackupSuccess(String location) {
    return 'Backup salvato: $location';
  }

  @override
  String exportBackupFailed(String error) {
    return 'Esportazione non riuscita: $error';
  }

  @override
  String get importBackupTitle => 'Importare il backup?';

  @override
  String get importBackupWarning => 'Le cartelle e i file audio del backup vengono aggiunti ai tuoi dati esistenti. Non viene eliminato nulla. I tag NFC già collegati restano associati alle tue cartelle e ai tuoi file audio esistenti e non vengono collegati a quelli importati.';

  @override
  String importBackupSuccess(int folders, int songs) {
    return 'Importati $folders cartelle e $songs file audio';
  }

  @override
  String importBackupTagsUnlinked(int count) {
    return '$count tag NFC erano già in uso e non sono stati collegati';
  }

  @override
  String importBackupLimitReached(int folders, int songs) {
    return 'Limite della versione gratuita raggiunto: $folders cartelle e $songs file audio non sono stati importati';
  }

  @override
  String importBackupFailed(String error) {
    return 'Importazione non riuscita: $error';
  }

  @override
  String get invalidBackupFile => 'Il file selezionato non è un backup valido di NFC Radio.';

  @override
  String get exportPremiumRequired => 'L\'esportazione dei dati è una funzione Premium. Passa a Premium per esportare tutti i file audio e le impostazioni.';

  @override
  String get exportSelectTitle => 'Cosa vuoi esportare?';

  @override
  String get exportEverything => 'Tutto';

  @override
  String get exportEverythingDescription => 'Tutte le cartelle, i file audio e le impostazioni';

  @override
  String get exportButton => 'Esporta';

  @override
  String get nearbyShareSection => 'Condivisione nelle vicinanze';

  @override
  String get nearbySend => 'Invia';

  @override
  String get nearbySendDescription => 'Invia cartelle e file audio a un dispositivo vicino';

  @override
  String get nearbyReceive => 'Ricevi';

  @override
  String get nearbyReceiveDescription => 'Rendi questo dispositivo visibile ai mittenti vicini';

  @override
  String get nearbySendToDevice => 'Invia a un dispositivo vicino';

  @override
  String get nearbySendTitle => 'Invia';

  @override
  String get nearbySelectContent => 'Cosa vuoi inviare?';

  @override
  String get nearbySelectHint => 'Le cartelle vengono inviate con sottocartelle, tag NFC e impostazioni.';

  @override
  String nearbySelectionSummary(int folders, int songs) {
    return '$folders cartelle, $songs file audio singoli';
  }

  @override
  String nearbyFolderContent(int count) {
    return '$count file audio';
  }

  @override
  String get nearbyNext => 'Avanti';

  @override
  String get nearbyChooseDevice => 'Scegli un dispositivo';

  @override
  String get nearbySearching => 'Ricerca di dispositivi vicini…';

  @override
  String get nearbySearchHint => 'Sull\'altro dispositivo apri NFC Radio e scegli Impostazioni → Condivisione nelle vicinanze → Ricevi.';

  @override
  String get nearbyViaWifi => 'Wi-Fi';

  @override
  String get nearbyViaWifiDirect => 'Wi-Fi Direct';

  @override
  String get nearbyWifiOff => 'Il Wi-Fi è disattivato. Attivalo per trovare dispositivi vicini.';

  @override
  String get nearbyTurnOnWifi => 'Attiva';

  @override
  String get nearbyWifiDirectUnsupported => 'Wi-Fi Direct richiede Android 13 o successivo. Entrambi i dispositivi devono essere nella stessa rete Wi-Fi.';

  @override
  String get nearbyWifiDirectNoPermission => 'Senza l\'autorizzazione vengono trovati solo i dispositivi nella stessa rete Wi-Fi.';

  @override
  String get nearbyGrantPermission => 'Consenti';

  @override
  String get nearbyWifiDirectFailed => 'Impossibile avviare Wi-Fi Direct. I dispositivi nella stessa rete Wi-Fi vengono comunque trovati.';

  @override
  String get nearbyPermissionTitle => 'Condividi senza rete Wi-Fi';

  @override
  String get nearbyPermissionText => 'Per condividere senza una rete Wi-Fi comune, NFC Radio usa Wi-Fi Direct. Android richiede per questo l\'autorizzazione \"Dispositivi nelle vicinanze\". NFC Radio non usa la tua posizione.';

  @override
  String get nearbyNotNow => 'Non ora';

  @override
  String get nearbyContinue => 'Continua';

  @override
  String get nearbyPreparing => 'Preparazione…';

  @override
  String nearbyConnecting(String device) {
    return 'Connessione a $device…';
  }

  @override
  String nearbyConnectingWifiDirect(String device) {
    return 'Connessione a $device tramite Wi-Fi Direct…';
  }

  @override
  String nearbyWaitingForAccept(String device) {
    return 'In attesa che $device accetti…';
  }

  @override
  String get nearbyVerificationCode => 'Codice di verifica';

  @override
  String get nearbyCompareCode => 'Controlla che l\'altro dispositivo mostri lo stesso codice.';

  @override
  String nearbySending(String device) {
    return 'Invio a $device…';
  }

  @override
  String nearbyProgress(String done, String total) {
    return '$done di $total';
  }

  @override
  String get nearbySent => 'Inviato';

  @override
  String get nearbySendFailed => 'Invio non riuscito';

  @override
  String get nearbyReceiveFailed => 'Ricezione non riuscita';

  @override
  String nearbyResultMerged(int count, String folder) {
    return '$count file audio aggiunti a \"$folder\"';
  }

  @override
  String nearbyResultDuplicates(int count) {
    return '$count file audio erano già nella cartella';
  }

  @override
  String get nearbyErrorDeclined => 'L\'altro dispositivo ha rifiutato.';

  @override
  String get nearbyErrorBusy => 'L\'altro dispositivo è occupato con un altro trasferimento.';

  @override
  String get nearbyErrorTimeout => 'Nessuna risposta dall\'altro dispositivo.';

  @override
  String get nearbyErrorVersion => 'L\'altro dispositivo usa una versione incompatibile di NFC Radio. Aggiorna entrambe le app.';

  @override
  String get nearbyErrorTooLarge => 'La condivisione è troppo grande.';

  @override
  String get nearbyErrorNoSpace => 'Spazio libero insufficiente sul dispositivo ricevente.';

  @override
  String get nearbyErrorConnect => 'Impossibile connettersi all\'altro dispositivo.';

  @override
  String get nearbyErrorTransfer => 'Il trasferimento è stato interrotto.';

  @override
  String get nearbyErrorImport => 'Impossibile importare i dati ricevuti.';

  @override
  String get nearbyErrorCancelled => 'Il trasferimento è stato annullato.';

  @override
  String get nearbyReceiveTitle => 'Ricevi';

  @override
  String nearbyVisibleAs(String name) {
    return 'Visibile come $name';
  }

  @override
  String get nearbyRename => 'Cambia nome del dispositivo';

  @override
  String get nearbyDeviceName => 'Nome del dispositivo';

  @override
  String get nearbyWaitingForSender => 'In attesa di un mittente…';

  @override
  String get nearbyReceiveHint => 'Sull\'altro dispositivo apri NFC Radio, scegli Impostazioni → Condivisione nelle vicinanze → Invia e seleziona questo dispositivo.';

  @override
  String get nearbyLanVisible => 'Visibile nella rete Wi-Fi';

  @override
  String get nearbyLanNotVisible => 'Non visibile nella rete Wi-Fi';

  @override
  String get nearbyWifiDirectActive => 'Visibile tramite Wi-Fi Direct';

  @override
  String get nearbyVisibilityEnded => 'Questo dispositivo non è più visibile.';

  @override
  String get nearbyBeVisibleAgain => 'Torna visibile';

  @override
  String nearbyReceiving(String device) {
    return 'Ricezione da $device…';
  }

  @override
  String get nearbyImporting => 'Importazione…';

  @override
  String get nearbyReceived => 'Ricevuto';

  @override
  String nearbyOfferTitle(String device) {
    return '$device vuole inviarti';
  }

  @override
  String nearbyOfferStats(int songs, int tags, String size) {
    return '$songs file audio, $tags tag NFC, $size';
  }

  @override
  String nearbyOfferMore(int count) {
    return 'e altre $count';
  }

  @override
  String get nearbyOfferTagNote => 'I tag NFC già usati su questo dispositivo mantengono il collegamento attuale.';

  @override
  String get nearbyImportAsNewFolder => 'Importa come nuova cartella';

  @override
  String get nearbyAddToFolder => 'Aggiungi a una cartella esistente';

  @override
  String nearbyOfferLimitPreview(int folders, int songs) {
    return 'Versione gratuita: $folders cartelle e $songs file audio non verranno importati.';
  }

  @override
  String get nearbyAccept => 'Accetta';

  @override
  String get nearbyDecline => 'Rifiuta';

  @override
  String get nearbySharedSongsFolder => 'File audio condivisi';

  @override
  String nearbyOfferMergeLimitPreview(int songs) {
    return 'Versione gratuita: fino a $songs file audio non verranno aggiunti.';
  }

  @override
  String get nearbyTrustedDevice => 'Dispositivo attendibile';

  @override
  String get nearbyTrustedNoCode => 'Hai già condiviso con questo dispositivo. Non serve confrontare un codice.';

  @override
  String get nearbyIdentityChanged => 'Questo dispositivo ha un\'identità diversa dall\'ultima condivisione, ad esempio dopo aver reinstallato NFC Radio. Confronta il codice con attenzione.';

  @override
  String get nearbyTrustedDevicesTitle => 'Dispositivi attendibili';

  @override
  String get nearbyTrustedDevicesEmpty => 'Ancora nessun dispositivo attendibile. I dispositivi vengono ricordati dopo una condivisione riuscita.';

  @override
  String get nearbyTrustedDevicesHint => 'Con questi dispositivi non serve confrontare il codice. Ogni condivisione va comunque accettata.';

  @override
  String get nearbyForget => 'Dimentica';

  @override
  String get audiobookChaptersTitle => 'Capitoli trovati';

  @override
  String audiobookChaptersMessage(Object count, Object title) {
    return '«$title» ha $count capitoli. Aggiungere ogni capitolo come file audio separato?';
  }

  @override
  String get keepAsOneFile => 'Mantieni come un file';

  @override
  String get splitIntoChapters => 'Dividi in capitoli';

  @override
  String get splittingChapters => 'Divisione in capitoli…';

  @override
  String get splitChaptersFailed => 'Impossibile dividere il file in capitoli. È stato aggiunto come un unico file.';
}
