// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'NFC Radio';

  @override
  String get appVersion => 'Version de l\'application';

  @override
  String get settingsTitle => 'Paramètres';

  @override
  String get audioPacksTitle => 'Packs audio';

  @override
  String get audioStarterPacks => 'Packs de démarrage audio';

  @override
  String get browseAudioOnly => 'Parcourir uniquement les fichiers audio';

  @override
  String get filterAudio => 'Filtre: audio/*';

  @override
  String get filterAll => 'Filtre: */*';

  @override
  String get useKioskMode => 'Utiliser le mode kiosque';

  @override
  String get requiresSystemAlertPermission => 'Nécessite la permission SYSTEM_ALERT_WINDOW';

  @override
  String get nfcNotAvailable => 'Le NFC n\'est pas disponible sur cet appareil.';

  @override
  String get readyToScanNfc => 'Prêt à scanner les tags NFC';

  @override
  String get scanningForNfc => 'Recherche de tags NFC...';

  @override
  String get scanningPaused => 'Scan en pause';

  @override
  String get startScanning => 'Démarrer le scan';

  @override
  String get stopScanning => 'Arrêter le scan';

  @override
  String get noFoldersYet => 'Aucun dossier pour l\'instant. Créez un dossier pour organiser vos chansons!';

  @override
  String get addNewFolder => 'Ajouter un nouveau dossier';

  @override
  String get addAudioFile => 'Ajouter un fichier audio';

  @override
  String get addMultipleAudioFiles => 'Ajouter plusieurs';

  @override
  String get addNewSong => 'Ajouter une nouvelle chanson';

  @override
  String get editSong => 'Modifier la chanson';

  @override
  String get playbackOptions => 'Options de lecture';

  @override
  String get loopPlayback => 'Lecture en boucle';

  @override
  String get rememberPosition => 'Mémoriser la position';

  @override
  String get nfcConfiguration => 'Configuration NFC';

  @override
  String get nfcAssignedReady => 'NFC est assigné et prêt';

  @override
  String get waitingForNfc => 'En attente de tag NFC...';

  @override
  String newNfcDetected(Object nfcId) {
    return 'Nouveau NFC détecté: $nfcId...';
  }

  @override
  String get useThisNfc => 'Utiliser ce NFC';

  @override
  String get nfcTagAlreadyConnected => 'Tag NFC déjà connecté';

  @override
  String get nfcAlreadyConnectedTo => 'Ce tag NFC est déjà connecté à:';

  @override
  String get replaceConnectionQuestion => 'Voulez-vous remplacer la connexion?';

  @override
  String get keepExisting => 'Conserver l\'existant';

  @override
  String get replaceConnection => 'Remplacer la connexion';

  @override
  String get cancel => 'Annuler';

  @override
  String get create => 'Créer';

  @override
  String get save => 'Enregistrer';

  @override
  String get delete => 'Supprimer';

  @override
  String get deleteAll => 'Tout supprimer';

  @override
  String get editFolder => 'Modifier le dossier';

  @override
  String get deleteFolder => 'Supprimer le dossier';

  @override
  String get deleteSong => 'Supprimer la chanson';

  @override
  String get folderName => 'Nom du dossier';

  @override
  String get audioSource => 'Source audio';

  @override
  String get title => 'Titre';

  @override
  String get areYouSureDeleteFolder => 'Êtes-vous sûr de vouloir supprimer ce dossier?';

  @override
  String songsInFolder(Object count) {
    return 'Chansons dans le dossier: $count';
  }

  @override
  String get noteDeleteSongs => 'Note: Toutes les chansons dans ce dossier et leurs fichiers audio seront également supprimés.';

  @override
  String get areYouSureDeleteSong => 'Êtes-vous sûr de vouloir supprimer cette chanson?';

  @override
  String nfcMappingRemoved(Object nfcId) {
    return 'Cela supprimera également le mappage NFC pour: $nfcId';
  }

  @override
  String get audioFileDeleted => 'Le fichier audio sera également supprimé du stockage de l\'application.';

  @override
  String get upgradeToPremium => 'Passer à Premium';

  @override
  String get freeVersionLimit => 'Dans la version gratuite, vous pouvez ajouter jusqu\'à 2 dossiers avec 6 fichiers audio chacun.';

  @override
  String get upgradeToUnlock => 'Passez à Premium pour débloquer des dossiers et fichiers audio illimités, et soutenir les développeurs!';

  @override
  String get later => 'Plus tard';

  @override
  String get upgrade => 'Mettre à niveau';

  @override
  String get storageDebug => '🗄️ Débogage du stockage';

  @override
  String get storageServiceStatus => 'État du service de stockage:';

  @override
  String initialized(Object status) {
    return 'Initialisé: $status';
  }

  @override
  String platform(Object platform) {
    return 'Plateforme: $platform';
  }

  @override
  String get storageStatistics => 'Statistiques de stockage:';

  @override
  String get iapPremiumStatus => 'État IAP/Premium:';

  @override
  String premiumStatus(Object status) {
    return 'Premium: $status';
  }

  @override
  String get premiumNotAvailable => 'Premium: Non disponible (version non GP)';

  @override
  String get actions => 'Actions:';

  @override
  String get logDebugInfo => 'Journaliser les informations de débogage';

  @override
  String get forceReinitialize => 'Forcer la réinitialisation';

  @override
  String get clearAllData => 'Effacer toutes les données';

  @override
  String get logPremiumStatus => 'Journaliser l\'état premium';

  @override
  String get clearPremiumStatus => 'Effacer l\'état premium';

  @override
  String get close => 'Fermer';

  @override
  String get debugInformation => '🔍 Informations de débogage';

  @override
  String get nfcServiceStatus => 'État du service NFC:';

  @override
  String nfcAvailable(Object status) {
    return 'NFC disponible: $status';
  }

  @override
  String nfcScanning(Object status) {
    return 'Scan NFC: $status';
  }

  @override
  String currentUuid(Object uuid) {
    return 'UUID actuel: $uuid';
  }

  @override
  String get musicPlayerStatus => 'État du lecteur de musique:';

  @override
  String currentState(Object state) {
    return 'État actuel: $state';
  }

  @override
  String isPlaying(Object status) {
    return 'En lecture: $status';
  }

  @override
  String isPaused(Object status) {
    return 'En pause: $status';
  }

  @override
  String currentFile(Object file) {
    return 'Fichier actuel: $file';
  }

  @override
  String position(Object position) {
    return 'Position: $position';
  }

  @override
  String get songsMappings => 'Chansons et mappages:';

  @override
  String totalSongs(Object count) {
    return 'Total de chansons: $count';
  }

  @override
  String songWithUuid(Object index, Object title, Object uuid) {
    return 'Chanson $index: $title (UUID: $uuid)';
  }

  @override
  String get flavorInformation => 'Informations sur la version:';

  @override
  String githubRelease(Object status) {
    return 'Version GitHub: $status';
  }

  @override
  String fdroidRelease(Object status) {
    return 'Version F-Droid: $status';
  }

  @override
  String googlePlayRelease(Object status) {
    return 'Version Google Play: $status';
  }

  @override
  String get testPlayerState => 'Tester l\'état du lecteur';

  @override
  String get forceProcessUuid => 'Forcer le traitement de l\'UUID';

  @override
  String get resetTutorial => 'Réinitialiser le didacticiel';

  @override
  String importQuestion(Object name) {
    return 'Importer \"$name\"?';
  }

  @override
  String importDescription(Object count) {
    return 'Cela téléchargera $count fichiers audio et créera un nouveau dossier.';
  }

  @override
  String get importButton => 'Importer';

  @override
  String get downloadingAudioFiles => 'Téléchargement des fichiers audio...';

  @override
  String importSuccess(Object name) {
    return '\"$name\" importé avec succès';
  }

  @override
  String importFailed(Object name) {
    return 'Échec de l\'importation de fichiers depuis \"$name\"';
  }

  @override
  String get partialImport => 'Importation partielle';

  @override
  String importedFiles(Object failed, Object success) {
    return 'Fichiers importés: $success, mais $failed fichiers n\'ont pas pu être téléchargés:';
  }

  @override
  String get ok => 'OK';

  @override
  String failedToImport(Object error) {
    return 'Échec de l\'importation du dossier: $error';
  }

  @override
  String updateAvailable(Object version) {
    return 'Mise à jour v$version disponible';
  }

  @override
  String get newVersionAvailable => 'Une nouvelle version est disponible sur GitHub.';

  @override
  String get changelog => 'Journal des modifications:';

  @override
  String get noChangelog => 'Aucun journal des modifications fourni.';

  @override
  String get downloadUpdate => 'Télécharger';

  @override
  String get latestVersion => 'Vous avez la dernière version.';

  @override
  String updateCheckFailed(Object error) {
    return 'Erreur lors de la vérification des mises à jour: $error';
  }

  @override
  String get loadedData => '🎵 Vos chansons, dossiers et mappages NFC enregistrés ont été chargés!';

  @override
  String get failedToLoadData => '⚠️ Échec du chargement des données enregistrées. L\'application fonctionnera avec des données vides.';

  @override
  String get couldNotLoadTemplates => 'Impossible de charger les modèles.';

  @override
  String get retry => 'Réessayer';

  @override
  String get nfcLinkedAutomatically => '🔗 Tag NFC lié automatiquement';

  @override
  String audioSelected(Object name) {
    return '📥 Audio sélectionné: $name';
  }

  @override
  String get rejectedInvalidAudio => '❌ Rejeté: Le fichier sélectionné n\'est pas un fichier audio valide.';

  @override
  String get cannotSaveInvalidAudio => '❌ Impossible d\'enregistrer: Le fichier n\'est pas un fichier audio valide.';

  @override
  String get failedToLaunchAudioPicker => '❌ Échec du lancement du sélecteur audio';

  @override
  String get nfcTagLinked => '🔗 Tag NFC lié automatiquement';

  @override
  String get storageReinitialized => 'Stockage réinitialisé';

  @override
  String reinitializationFailed(Object error) {
    return 'Échec de la réinitialisation: $error';
  }

  @override
  String get allStorageDataCleared => 'Toutes les données de stockage effacées';

  @override
  String clearFailed(Object error) {
    return 'Échec de l\'effacement: $error';
  }

  @override
  String get storageDebugInfoLogged => 'Informations de débogage du stockage journalisées dans la console';

  @override
  String get debugInfoLogged => 'Informations de débogage journalisées dans la console';

  @override
  String get stateTestLogged => 'Test d\'état journalisé dans la console';

  @override
  String nfcOperationFailed(Object error) {
    return 'Opération NFC échouée: $error';
  }

  @override
  String get forceProcessedUuid => 'UUID actuel traité de force';

  @override
  String get tutorialReset => 'Didacticiel réinitialisé - s\'affichera au prochain redémarrage';

  @override
  String failedToOpenLink(Object error) {
    return '❌ Échec de l\'ouverture du lien: $error';
  }

  @override
  String get slideToLock => 'Faire glisser pour verrouiller';

  @override
  String get screenLocked => 'Écran verrouillé';

  @override
  String get swipeUpToUnlock => 'Faites glisser 3 doigts vers le haut pour déverrouiller';

  @override
  String get tutorialAddFolderTitle => 'Créer des collections musicales';

  @override
  String get tutorialAddFolderDesc => 'Appuyez sur \"Ajouter un nouveau dossier\" pour créer des dossiers et organiser votre collection de fichiers audio.';

  @override
  String get tutorialAddSongTitle => 'Ajoutez vos chansons';

  @override
  String get tutorialAddSongDesc => 'Une fois qu\'un dossier est créé, appuyez sur \"Ajouter un fichier audio\" pour sélectionner des fichiers audio sur votre appareil.';

  @override
  String get tutorialAttachFileTitle => 'Sélectionner un fichier audio';

  @override
  String get tutorialAttachFileDesc => 'Appuyez sur l\'icône du trombone pour sélectionner un fichier audio sur votre appareil.';

  @override
  String get tutorialConnectNfcTitle => 'Connecter un tag NFC';

  @override
  String get tutorialConnectNfcDesc => 'Approchez n\'importe quel tag NFC de l\'arrière de votre téléphone jusqu\'à ce qu\'il vibre pour connecter le tag au fichier audio pour la lecture.';

  @override
  String get tutorialSettingsTitle => 'Paramètres et packs de démarrage';

  @override
  String get tutorialSettingsDesc => 'Ouvrez le menu des paramètres pour trouver des packs de démarrage audio et d\'autres options.';

  @override
  String get limitReached => 'Limite atteinte';

  @override
  String get folderLimitReached => 'Vous avez atteint la limite de 2 dossiers. Pour en ajouter plus, veuillez passer à la version premium.';

  @override
  String get songLimitReached => 'Vous avez atteint la limite de 6 chansons par dossier. Pour en ajouter plus, veuillez passer à la version premium.';

  @override
  String get themeColor => 'Couleur du thème';

  @override
  String lastDetected(Object uuid) {
    return 'Dernier détecté : $uuid';
  }

  @override
  String assignedNfc(Object id) {
    return 'NFC assigné : $id...';
  }

  @override
  String get edit => 'Modifier';

  @override
  String get connected => 'Connecté';

  @override
  String get nfcScanningStarted => 'Scan NFC démarré';

  @override
  String get nfcScanningStopped => 'Scan NFC arrêté';

  @override
  String get stopNfc => 'Arrêter le NFC';

  @override
  String get startNfc => 'Démarrer le NFC';

  @override
  String storageError(Object error, Object operation) {
    return 'Erreur de stockage : Échec de $operation. Erreur : $error';
  }

  @override
  String get white => 'Blanc';

  @override
  String get cappuccino => 'Cappuccino';

  @override
  String get black => 'Noir';

  @override
  String get needNfcTagsTitle => 'Envie d\'un petit extra?';

  @override
  String get songActions => 'Actions de chanson';

  @override
  String get moveToFolder => 'Déplacer vers le dossier...';

  @override
  String get copyToFolder => 'Copier vers le dossier...';

  @override
  String get moveSongToFolder => 'Déplacer la chanson vers le dossier';

  @override
  String get copySongToFolder => 'Copier la chanson vers le dossier';

  @override
  String songMovedToFolder(Object folderName) {
    return 'Chanson déplacée vers \"$folderName\"';
  }

  @override
  String songCopiedToFolder(Object folderName) {
    return 'Chanson copiée vers \"$folderName\"';
  }

  @override
  String get nfcConflictDetected => 'Conflit NFC détecté';

  @override
  String get nfcConflictDescription => 'Le dossier de destination contient déjà une chanson connectée à la même étiquette NFC.';

  @override
  String nfcTagId(Object nfcId) {
    return 'Étiquette NFC : $nfcId...';
  }

  @override
  String get existingSongInFolder => 'Chanson existante dans le dossier :';

  @override
  String get whatWouldYouLikeToDo => 'Que voudriez-vous faire ?';

  @override
  String get moveWithoutNfc => 'Déplacer/Copier sans NFC';

  @override
  String get replaceNfcConnection => 'Remplacer la connexion NFC';

  @override
  String get showAudioControlsOnLockscreen => 'Afficher les contrôles audio sur l\'écran de verrouillage';

  @override
  String get connectNfc => 'Connecter NFC';

  @override
  String get disconnectNfc => 'Déconnecter NFC';

  @override
  String get shufflePlayback => 'Aléatoire';

  @override
  String get loopPlaylist => 'Boucler la liste';

  @override
  String get nfcTagMode => 'Action du tag';

  @override
  String get nfcTagModeToggle => 'Lecture/pause';

  @override
  String get nfcTagModeToggleDescription => 'Chaque scan alterne entre lecture et pause.';

  @override
  String get nfcTagModeNextTrack => 'Titre suivant';

  @override
  String get nfcTagModeNextTrackDescription => 'Chaque scan lit le titre suivant. Le tag d\'un morceau le relance depuis le début.';

  @override
  String get nfcTagModePlayWhilePresent => 'Lire tant que le tag est posé';

  @override
  String get nfcTagModePlayWhilePresentDescription => 'Poser le tag lance la lecture, le retirer la met en pause.';

  @override
  String get folderHasNoSongs => 'Le dossier n\'a pas de chansons à lire';

  @override
  String get nfcAlreadyConnectedToFolder => 'Cette balise NFC est déjà connectée au dossier :';

  @override
  String get nfcAlreadyConnectedToSongInFolder => 'Cette balise NFC est déjà connectée à une chanson dans ce dossier :';

  @override
  String filesAdded(Object count) {
    return '$count fichiers audio ajoutés';
  }

  @override
  String get scanNfcForFolder => 'Scanner le tag NFC pour le dossier';

  @override
  String get holdNfcTagNearDevice => 'Approchez un tag NFC de votre appareil pour le connecter à ce dossier.';

  @override
  String get folderNfcConnected => 'Tag NFC connecté au dossier';

  @override
  String get sleepTimer => 'Minuterie de sommeil';

  @override
  String get sleepTimerDuration => 'Durée';

  @override
  String sleepTimerMinutes(Object minutes) {
    return '$minutes min';
  }

  @override
  String get autoSleepTimer => 'Activer automatiquement';

  @override
  String get autoSleepTimerDescription => 'Démarrer automatiquement la minuterie lors de la lecture';

  @override
  String get restrictToHours => 'Uniquement pendant certaines heures';

  @override
  String get sleepTimerFrom => 'De';

  @override
  String get sleepTimerTo => 'À';

  @override
  String sleepTimerRemaining(Object time) {
    return 'Sommeil : $time';
  }

  @override
  String get sleepTimerCancelled => 'Minuterie de sommeil annulée';

  @override
  String get quickConnectTagMode => 'Mode Connexion Rapide Tag';

  @override
  String get quickConnectSelectFirst => 'Veuillez d\'abord sélectionner un fichier audio ou un dossier';

  @override
  String get addSubfolder => 'Ajouter un sous-dossier';

  @override
  String get noSubfoldersYet => 'Aucun sous-dossier pour l\'instant. Ajoutez-en un !';

  @override
  String deleteGroupWarning(int subCount, int songCount) {
    return 'Cela supprimera $subCount sous-dossier(s) et $songCount chanson(s).';
  }

  @override
  String get convertToGroup => 'Convertir en groupe';

  @override
  String get convertToGroupDescription => 'Vos chansons seront déplacées dans un nouveau sous-dossier. Le dossier devient un groupe auquel vous pouvez ajouter d\'autres sous-dossiers.';

  @override
  String get subfolderName => 'Nom du sous-dossier';

  @override
  String get convert => 'Convertir';

  @override
  String get play => 'Lire';

  @override
  String get pause => 'Pause';

  @override
  String get moreActions => 'Plus d\'actions';

  @override
  String get done => 'Terminé';

  @override
  String get quickConnectHint => 'Touchez un fichier audio ou un dossier, puis approchez un tag NFC de votre téléphone.';

  @override
  String quickConnectHoldTag(String name) {
    return 'Approchez maintenant un tag NFC de votre téléphone pour connecter « $name ».';
  }

  @override
  String audioFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers audio',
      one: '1 fichier audio',
      zero: 'Aucun fichier audio',
    );
    return '$_temp0';
  }

  @override
  String subfolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sous-dossiers',
      one: '1 sous-dossier',
    );
    return '$_temp0';
  }

  @override
  String get emptyStateTitle => 'Créons votre radio';

  @override
  String get figuresSection => 'Figurines';

  @override
  String get couldNotLoadFigures => 'Impossible de charger les figurines';

  @override
  String get figureFree => 'Gratuit';

  @override
  String get figuresShowAll => 'Tout afficher';

  @override
  String get aboutSection => 'À propos';

  @override
  String get backupSection => 'Sauvegarde';

  @override
  String get exportBackup => 'Exporter les données';

  @override
  String get exportBackupDescription => 'Enregistrer les fichiers audio et paramètres dans un fichier ZIP';

  @override
  String get importBackup => 'Importer les données';

  @override
  String get importBackupDescription => 'Ajouter des fichiers audio et dossiers depuis un fichier ZIP';

  @override
  String get creatingBackup => 'Création de la sauvegarde...';

  @override
  String get restoringBackup => 'Importation de la sauvegarde...';

  @override
  String exportBackupSuccess(String location) {
    return 'Sauvegarde enregistrée : $location';
  }

  @override
  String exportBackupFailed(String error) {
    return 'Échec de l\'exportation : $error';
  }

  @override
  String get importBackupTitle => 'Importer la sauvegarde ?';

  @override
  String get importBackupWarning => 'Les dossiers et fichiers audio de la sauvegarde sont ajoutés à vos données existantes. Rien n\'est supprimé. Les tags NFC déjà connectés restent associés à vos dossiers et fichiers audio existants et ne sont pas connectés aux éléments importés.';

  @override
  String importBackupSuccess(int folders, int songs) {
    return '$folders dossiers et $songs fichiers audio importés';
  }

  @override
  String importBackupTagsUnlinked(int count) {
    return '$count tags NFC étaient déjà utilisés et n\'ont pas été connectés';
  }

  @override
  String importBackupLimitReached(int folders, int songs) {
    return 'Limite de la version gratuite atteinte : $folders dossiers et $songs fichiers audio n\'ont pas été importés';
  }

  @override
  String importBackupFailed(String error) {
    return 'Échec de l\'importation : $error';
  }

  @override
  String get invalidBackupFile => 'Le fichier sélectionné n\'est pas une sauvegarde NFC Radio valide.';

  @override
  String get exportPremiumRequired => 'L\'exportation des données est une fonctionnalité Premium. Passez à Premium pour exporter tous les fichiers audio et paramètres.';

  @override
  String get exportSelectTitle => 'Que voulez-vous exporter ?';

  @override
  String get exportEverything => 'Tout';

  @override
  String get exportEverythingDescription => 'Tous les dossiers, fichiers audio et paramètres';

  @override
  String get exportButton => 'Exporter';

  @override
  String get nearbyShareSection => 'Partage à proximité';

  @override
  String get nearbySend => 'Envoyer';

  @override
  String get nearbySendDescription => 'Envoyer des dossiers et fichiers audio à un appareil à proximité';

  @override
  String get nearbyReceive => 'Recevoir';

  @override
  String get nearbyReceiveDescription => 'Rendre cet appareil visible pour les expéditeurs à proximité';

  @override
  String get nearbySendToDevice => 'Envoyer à un appareil à proximité';

  @override
  String get nearbySendTitle => 'Envoyer';

  @override
  String get nearbySelectContent => 'Que veux-tu envoyer ?';

  @override
  String get nearbySelectHint => 'Les dossiers sont envoyés avec leurs sous-dossiers, tags NFC et réglages.';

  @override
  String nearbySelectionSummary(int folders, int songs) {
    return '$folders dossiers, $songs fichiers audio individuels';
  }

  @override
  String nearbyFolderContent(int count) {
    return '$count fichiers audio';
  }

  @override
  String get nearbyNext => 'Suivant';

  @override
  String get nearbyChooseDevice => 'Choisir un appareil';

  @override
  String get nearbySearching => 'Recherche d\'appareils à proximité…';

  @override
  String get nearbySearchHint => 'Sur l\'autre appareil, ouvre NFC Radio et choisis Paramètres → Partage à proximité → Recevoir.';

  @override
  String get nearbyViaWifi => 'Wi-Fi';

  @override
  String get nearbyViaWifiDirect => 'Wi-Fi Direct';

  @override
  String get nearbyWifiOff => 'Le Wi-Fi est désactivé. Active-le pour trouver des appareils à proximité.';

  @override
  String get nearbyTurnOnWifi => 'Activer';

  @override
  String get nearbyWifiDirectUnsupported => 'Wi-Fi Direct nécessite Android 13 ou plus récent. Les deux appareils doivent être sur le même Wi-Fi.';

  @override
  String get nearbyWifiDirectNoPermission => 'Sans l\'autorisation, seuls les appareils sur le même Wi-Fi sont trouvés.';

  @override
  String get nearbyGrantPermission => 'Autoriser';

  @override
  String get nearbyWifiDirectFailed => 'Impossible de démarrer Wi-Fi Direct. Les appareils sur le même Wi-Fi sont toujours trouvés.';

  @override
  String get nearbyPermissionTitle => 'Partager sans réseau Wi-Fi';

  @override
  String get nearbyPermissionText => 'Pour partager sans réseau Wi-Fi commun, NFC Radio utilise Wi-Fi Direct. Android exige pour cela l\'autorisation « Appareils à proximité ». NFC Radio n\'utilise pas ta position.';

  @override
  String get nearbyNotNow => 'Pas maintenant';

  @override
  String get nearbyContinue => 'Continuer';

  @override
  String get nearbyPreparing => 'Préparation…';

  @override
  String nearbyConnecting(String device) {
    return 'Connexion à $device…';
  }

  @override
  String nearbyConnectingWifiDirect(String device) {
    return 'Connexion à $device via Wi-Fi Direct…';
  }

  @override
  String nearbyWaitingForAccept(String device) {
    return 'En attente de l\'acceptation de $device…';
  }

  @override
  String get nearbyVerificationCode => 'Code de vérification';

  @override
  String get nearbyCompareCode => 'Vérifie que l\'autre appareil affiche le même code.';

  @override
  String nearbySending(String device) {
    return 'Envoi à $device…';
  }

  @override
  String nearbyProgress(String done, String total) {
    return '$done sur $total';
  }

  @override
  String get nearbySent => 'Envoyé';

  @override
  String get nearbySendFailed => 'Échec de l\'envoi';

  @override
  String get nearbyReceiveFailed => 'Échec de la réception';

  @override
  String nearbyResultMerged(int count, String folder) {
    return '$count fichiers audio ajoutés à « $folder »';
  }

  @override
  String nearbyResultDuplicates(int count) {
    return '$count fichiers audio étaient déjà dans le dossier';
  }

  @override
  String get nearbyErrorDeclined => 'L\'autre appareil a refusé.';

  @override
  String get nearbyErrorBusy => 'L\'autre appareil est occupé par un autre transfert.';

  @override
  String get nearbyErrorTimeout => 'Pas de réponse de l\'autre appareil.';

  @override
  String get nearbyErrorVersion => 'L\'autre appareil utilise une version incompatible de NFC Radio. Mets à jour les deux applis.';

  @override
  String get nearbyErrorTooLarge => 'Le partage est trop volumineux.';

  @override
  String get nearbyErrorNoSpace => 'Pas assez d\'espace libre sur l\'appareil récepteur.';

  @override
  String get nearbyErrorConnect => 'Impossible de se connecter à l\'autre appareil.';

  @override
  String get nearbyErrorTransfer => 'Le transfert a été interrompu.';

  @override
  String get nearbyErrorImport => 'Les données reçues n\'ont pas pu être importées.';

  @override
  String get nearbyErrorCancelled => 'Le transfert a été annulé.';

  @override
  String get nearbyReceiveTitle => 'Recevoir';

  @override
  String nearbyVisibleAs(String name) {
    return 'Visible en tant que $name';
  }

  @override
  String get nearbyRename => 'Modifier le nom de l\'appareil';

  @override
  String get nearbyDeviceName => 'Nom de l\'appareil';

  @override
  String get nearbyWaitingForSender => 'En attente d\'un expéditeur…';

  @override
  String get nearbyReceiveHint => 'Sur l\'autre appareil, ouvre NFC Radio, choisis Paramètres → Partage à proximité → Envoyer et sélectionne cet appareil.';

  @override
  String get nearbyLanVisible => 'Visible sur le réseau Wi-Fi';

  @override
  String get nearbyLanNotVisible => 'Non visible sur le réseau Wi-Fi';

  @override
  String get nearbyWifiDirectActive => 'Visible via Wi-Fi Direct';

  @override
  String get nearbyVisibilityEnded => 'Cet appareil n\'est plus visible.';

  @override
  String get nearbyBeVisibleAgain => 'Redevenir visible';

  @override
  String nearbyReceiving(String device) {
    return 'Réception depuis $device…';
  }

  @override
  String get nearbyImporting => 'Importation…';

  @override
  String get nearbyReceived => 'Reçu';

  @override
  String nearbyOfferTitle(String device) {
    return '$device veut t\'envoyer';
  }

  @override
  String nearbyOfferStats(int songs, int tags, String size) {
    return '$songs fichiers audio, $tags tags NFC, $size';
  }

  @override
  String nearbyOfferMore(int count) {
    return 'et $count de plus';
  }

  @override
  String get nearbyOfferTagNote => 'Les tags NFC déjà utilisés sur cet appareil gardent leur connexion actuelle.';

  @override
  String get nearbyImportAsNewFolder => 'Importer comme nouveau dossier';

  @override
  String get nearbyAddToFolder => 'Ajouter à un dossier existant';

  @override
  String nearbyOfferLimitPreview(int folders, int songs) {
    return 'Version gratuite : $folders dossiers et $songs fichiers audio ne seront pas importés.';
  }

  @override
  String get nearbyAccept => 'Accepter';

  @override
  String get nearbyDecline => 'Refuser';

  @override
  String get nearbySharedSongsFolder => 'Fichiers audio partagés';

  @override
  String nearbyOfferMergeLimitPreview(int songs) {
    return 'Version gratuite : jusqu\'à $songs fichiers audio ne seront pas ajoutés.';
  }

  @override
  String get nearbyTrustedDevice => 'Appareil de confiance';

  @override
  String get nearbyTrustedNoCode => 'Tu as déjà partagé avec cet appareil. Pas besoin de comparer un code.';

  @override
  String get nearbyIdentityChanged => 'Cet appareil a une autre identité que lors du dernier partage, par exemple après une réinstallation de NFC Radio. Compare le code attentivement.';

  @override
  String get nearbyTrustedDevicesTitle => 'Appareils de confiance';

  @override
  String get nearbyTrustedDevicesEmpty => 'Aucun appareil de confiance pour l\'instant. Les appareils sont mémorisés après un partage réussi.';

  @override
  String get nearbyTrustedDevicesHint => 'Avec ces appareils, aucune comparaison de code n\'est nécessaire. Chaque partage doit quand même être accepté.';

  @override
  String get nearbyForget => 'Oublier';

  @override
  String get audiobookChaptersTitle => 'Chapitres trouvés';

  @override
  String audiobookChaptersMessage(Object count, Object title) {
    return '« $title » contient $count chapitres. Ajouter chaque chapitre comme fichier audio séparé ?';
  }

  @override
  String get keepAsOneFile => 'Garder en un seul fichier';

  @override
  String get splitIntoChapters => 'Diviser en chapitres';

  @override
  String get splittingChapters => 'Division en chapitres…';

  @override
  String get splitChaptersFailed => 'Impossible de diviser le fichier en chapitres. Il a été ajouté en un seul fichier.';
}
