// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'NFC Radio';

  @override
  String get appVersion => 'Versión de la aplicación';

  @override
  String get settingsTitle => 'Configuración';

  @override
  String get audioPacksTitle => 'Paquetes de audio';

  @override
  String get audioStarterPacks => 'Paquetes de inicio de audio';

  @override
  String get browseAudioOnly => 'Examinar solo archivos de audio';

  @override
  String get filterAudio => 'Filtro: audio/*';

  @override
  String get filterAll => 'Filtro: */*';

  @override
  String get useKioskMode => 'Usar modo quiosco';

  @override
  String get requiresSystemAlertPermission => 'Requiere permiso SYSTEM_ALERT_WINDOW';

  @override
  String get nfcNotAvailable => 'NFC no está disponible en este dispositivo.';

  @override
  String get readyToScanNfc => 'Listo para escanear etiquetas NFC';

  @override
  String get scanningForNfc => 'Escaneando etiquetas NFC...';

  @override
  String get scanningPaused => 'Escaneo pausado';

  @override
  String get startScanning => 'Iniciar escaneo';

  @override
  String get stopScanning => 'Detener escaneo';

  @override
  String get noFoldersYet => 'Todavía no hay carpetas. ¡Cree una carpeta para organizar sus canciones!';

  @override
  String get addNewFolder => 'Agregar nueva carpeta';

  @override
  String get addAudioFile => 'Agregar archivo de audio';

  @override
  String get addMultipleAudioFiles => 'Agregar múltiples';

  @override
  String get addNewSong => 'Agregar nueva canción';

  @override
  String get editSong => 'Editar canción';

  @override
  String get playbackOptions => 'Opciones de reproducción';

  @override
  String get loopPlayback => 'Reproducción en bucle';

  @override
  String get rememberPosition => 'Recordar posición';

  @override
  String get nfcConfiguration => 'Configuración NFC';

  @override
  String get nfcAssignedReady => 'NFC está asignado y listo';

  @override
  String get waitingForNfc => 'Esperando etiqueta NFC...';

  @override
  String newNfcDetected(Object nfcId) {
    return 'Nuevo NFC detectado: $nfcId...';
  }

  @override
  String get useThisNfc => 'Usar este NFC';

  @override
  String get nfcTagAlreadyConnected => 'Etiqueta NFC ya conectada';

  @override
  String get nfcAlreadyConnectedTo => 'Esta etiqueta NFC ya está conectada a:';

  @override
  String get replaceConnectionQuestion => '¿Desea reemplazar la conexión?';

  @override
  String get keepExisting => 'Mantener existente';

  @override
  String get replaceConnection => 'Reemplazar conexión';

  @override
  String get cancel => 'Cancelar';

  @override
  String get create => 'Crear';

  @override
  String get save => 'Guardar';

  @override
  String get delete => 'Eliminar';

  @override
  String get deleteAll => 'Eliminar todo';

  @override
  String get editFolder => 'Editar carpeta';

  @override
  String get deleteFolder => 'Eliminar carpeta';

  @override
  String get deleteSong => 'Eliminar canción';

  @override
  String get folderName => 'Nombre de la carpeta';

  @override
  String get audioSource => 'Fuente de audio';

  @override
  String get title => 'Título';

  @override
  String get areYouSureDeleteFolder => '¿Está seguro de que desea eliminar esta carpeta?';

  @override
  String songsInFolder(Object count) {
    return 'Canciones en la carpeta: $count';
  }

  @override
  String get noteDeleteSongs => 'Nota: Todas las canciones en esta carpeta y sus archivos de audio también se eliminarán.';

  @override
  String get areYouSureDeleteSong => '¿Está seguro de que desea eliminar esta canción?';

  @override
  String nfcMappingRemoved(Object nfcId) {
    return 'Esto también eliminará el mapeo NFC para: $nfcId';
  }

  @override
  String get audioFileDeleted => 'El archivo de audio también se eliminará del almacenamiento de la aplicación.';

  @override
  String get upgradeToPremium => 'Actualizar a Premium';

  @override
  String get freeVersionLimit => 'En la versión gratuita, puede agregar hasta 2 carpetas con 6 archivos de audio cada una.';

  @override
  String get upgradeToUnlock => 'Actualice a Premium para desbloquear carpetas y archivos de audio ilimitados, ¡y apoye a los desarrolladores!';

  @override
  String get later => 'Más tarde';

  @override
  String get upgrade => 'Actualizar';

  @override
  String get storageDebug => '🗄️ Depuración de almacenamiento';

  @override
  String get storageServiceStatus => 'Estado del servicio de almacenamiento:';

  @override
  String initialized(Object status) {
    return 'Inicializado: $status';
  }

  @override
  String platform(Object platform) {
    return 'Plataforma: $platform';
  }

  @override
  String get storageStatistics => 'Estadísticas de almacenamiento:';

  @override
  String get iapPremiumStatus => 'Estado de IAP/Premium:';

  @override
  String premiumStatus(Object status) {
    return 'Premium: $status';
  }

  @override
  String get premiumNotAvailable => 'Premium: No disponible (versión no GP)';

  @override
  String get actions => 'Acciones:';

  @override
  String get logDebugInfo => 'Registrar información de depuración';

  @override
  String get forceReinitialize => 'Forzar reinicialización';

  @override
  String get clearAllData => 'Borrar todos los datos';

  @override
  String get logPremiumStatus => 'Registrar estado premium';

  @override
  String get clearPremiumStatus => 'Borrar estado premium';

  @override
  String get close => 'Cerrar';

  @override
  String get debugInformation => '🔍 Información de depuración';

  @override
  String get nfcServiceStatus => 'Estado del servicio NFC:';

  @override
  String nfcAvailable(Object status) {
    return 'NFC disponible: $status';
  }

  @override
  String nfcScanning(Object status) {
    return 'Escaneo NFC: $status';
  }

  @override
  String currentUuid(Object uuid) {
    return 'UUID actual: $uuid';
  }

  @override
  String get musicPlayerStatus => 'Estado del reproductor de música:';

  @override
  String currentState(Object state) {
    return 'Estado actual: $state';
  }

  @override
  String isPlaying(Object status) {
    return 'Se está reproduciendo: $status';
  }

  @override
  String isPaused(Object status) {
    return 'Está pausado: $status';
  }

  @override
  String currentFile(Object file) {
    return 'Archivo actual: $file';
  }

  @override
  String position(Object position) {
    return 'Posición: $position';
  }

  @override
  String get songsMappings => 'Canciones y mapeos:';

  @override
  String totalSongs(Object count) {
    return 'Total de canciones: $count';
  }

  @override
  String songWithUuid(Object index, Object title, Object uuid) {
    return 'Canción $index: $title (UUID: $uuid)';
  }

  @override
  String get flavorInformation => 'Información de sabor:';

  @override
  String githubRelease(Object status) {
    return 'Versión de GitHub: $status';
  }

  @override
  String fdroidRelease(Object status) {
    return 'Versión de F-Droid: $status';
  }

  @override
  String googlePlayRelease(Object status) {
    return 'Versión de Google Play: $status';
  }

  @override
  String get testPlayerState => 'Probar estado del reproductor';

  @override
  String get forceProcessUuid => 'Forzar procesamiento de UUID';

  @override
  String get resetTutorial => 'Restablecer tutorial';

  @override
  String importQuestion(Object name) {
    return '¿Importar \"$name\"?';
  }

  @override
  String importDescription(Object count) {
    return 'Esto descargará $count archivos de audio y creará una nueva carpeta.';
  }

  @override
  String get importButton => 'Importar';

  @override
  String get downloadingAudioFiles => 'Descargando archivos de audio...';

  @override
  String importSuccess(Object name) {
    return '\"$name\" importado correctamente';
  }

  @override
  String importFailed(Object name) {
    return 'No se pudieron importar archivos de \"$name\"';
  }

  @override
  String get partialImport => 'Importación parcial';

  @override
  String importedFiles(Object failed, Object success) {
    return 'Se importaron $success archivos, pero $failed archivos no se pudieron descargar:';
  }

  @override
  String get ok => 'OK';

  @override
  String failedToImport(Object error) {
    return 'Error al importar la carpeta: $error';
  }

  @override
  String updateAvailable(Object version) {
    return 'Actualización v$version disponible';
  }

  @override
  String get newVersionAvailable => 'Una nueva versión está disponible en GitHub.';

  @override
  String get changelog => 'Registro de cambios:';

  @override
  String get noChangelog => 'No se proporcionó registro de cambios.';

  @override
  String get downloadUpdate => 'Descargar';

  @override
  String get latestVersion => 'Tienes la última versión.';

  @override
  String updateCheckFailed(Object error) {
    return 'Error al verificar actualizaciones: $error';
  }

  @override
  String get loadedData => '🎵 ¡Se cargaron tus canciones, carpetas y mapeos NFC guardados!';

  @override
  String get failedToLoadData => '⚠️ Error al cargar los datos guardados. La aplicación funcionará con datos vacíos.';

  @override
  String get couldNotLoadTemplates => 'No se pudieron cargar las plantillas.';

  @override
  String get retry => 'Reintentar';

  @override
  String get nfcLinkedAutomatically => '🔗 Etiqueta NFC vinculada automáticamente';

  @override
  String audioSelected(Object name) {
    return '📥 Audio seleccionado: $name';
  }

  @override
  String get rejectedInvalidAudio => '❌ Rechazado: El archivo seleccionado no es un archivo de audio válido.';

  @override
  String get cannotSaveInvalidAudio => '❌ No se puede guardar: El archivo no es un archivo de audio válido.';

  @override
  String get failedToLaunchAudioPicker => '❌ Error al iniciar el selector de audio';

  @override
  String get nfcTagLinked => '🔗 Etiqueta NFC vinculada automáticamente';

  @override
  String get storageReinitialized => 'Almacenamiento reinicializado';

  @override
  String reinitializationFailed(Object error) {
    return 'Error en la reinicialización: $error';
  }

  @override
  String get allStorageDataCleared => 'Todos los datos de almacenamiento borrados';

  @override
  String clearFailed(Object error) {
    return 'Error al borrar: $error';
  }

  @override
  String get storageDebugInfoLogged => 'Información de depuración de almacenamiento registrada en la consola';

  @override
  String get debugInfoLogged => 'Información de depuración registrada en la consola';

  @override
  String get stateTestLogged => 'Prueba de estado registrada en la consola';

  @override
  String nfcOperationFailed(Object error) {
    return 'Operación NFC fallida: $error';
  }

  @override
  String get forceProcessedUuid => 'UUID actual procesado forzadamente';

  @override
  String get tutorialReset => 'Tutorial reiniciado: se mostrará en el próximo reinicio';

  @override
  String failedToOpenLink(Object error) {
    return '❌ Error al abrir el enlace: $error';
  }

  @override
  String get slideToLock => 'Deslizar para bloquear';

  @override
  String get screenLocked => 'Pantalla bloqueada';

  @override
  String get swipeUpToUnlock => 'Desliza 3 dedos hacia arriba para desbloquear';

  @override
  String get tutorialAddFolderTitle => 'Crear colecciones de música';

  @override
  String get tutorialAddFolderDesc => 'Toca \"Agregar nueva carpeta\" para crear carpetas y organizar tu colección de archivos de audio.';

  @override
  String get tutorialAddSongTitle => 'Agrega tus canciones';

  @override
  String get tutorialAddSongDesc => 'Una vez creada una carpeta, toca \"Agregar archivo de audio\" para seleccionar archivos de audio de tu dispositivo.';

  @override
  String get tutorialAttachFileTitle => 'Seleccionar archivo de audio';

  @override
  String get tutorialAttachFileDesc => 'Toca el icono del clip para seleccionar un archivo de audio de tu dispositivo.';

  @override
  String get tutorialConnectNfcTitle => 'Conectar etiqueta NFC';

  @override
  String get tutorialConnectNfcDesc => 'Acerca cualquier etiqueta NFC a la parte posterior de tu teléfono hasta que vibre para conectar la etiqueta al archivo de audio para su reproducción.';

  @override
  String get tutorialSettingsTitle => 'Configuración y paquetes de inicio';

  @override
  String get tutorialSettingsDesc => 'Abre el menú de configuración para encontrar paquetes de inicio de audio y otras opciones.';

  @override
  String get limitReached => 'Límite alcanzado';

  @override
  String get folderLimitReached => 'Has alcanzado el límite de 2 carpetas. Para añadir más, por favor actualiza a la versión premium.';

  @override
  String get songLimitReached => 'Has alcanzado el límite de 6 canciones por carpeta. Para añadir más, por favor actualiza a la versión premium.';

  @override
  String get themeColor => 'Color del tema';

  @override
  String lastDetected(Object uuid) {
    return 'Último detectado: $uuid';
  }

  @override
  String assignedNfc(Object id) {
    return 'NFC asignado: $id...';
  }

  @override
  String get edit => 'Editar';

  @override
  String get connected => 'Conectado';

  @override
  String get nfcScanningStarted => 'Escaneo NFC iniciado';

  @override
  String get nfcScanningStopped => 'Escaneo NFC detenido';

  @override
  String get stopNfc => 'Detener NFC';

  @override
  String get startNfc => 'Iniciar NFC';

  @override
  String storageError(Object error, Object operation) {
    return 'Error de almacenamiento: Fallo al $operation. Error: $error';
  }

  @override
  String get white => 'Blanco';

  @override
  String get cappuccino => 'Capuchino';

  @override
  String get black => 'Negro';

  @override
  String get needNfcTagsTitle => '¿Quieres algunos extras?';

  @override
  String get songActions => 'Acciones de canción';

  @override
  String get moveToFolder => 'Mover a carpeta...';

  @override
  String get copyToFolder => 'Copiar a carpeta...';

  @override
  String get moveSongToFolder => 'Mover canción a carpeta';

  @override
  String get copySongToFolder => 'Copiar canción a carpeta';

  @override
  String songMovedToFolder(Object folderName) {
    return 'Canción movida a \"$folderName\"';
  }

  @override
  String songCopiedToFolder(Object folderName) {
    return 'Canción copiada a \"$folderName\"';
  }

  @override
  String get nfcConflictDetected => 'Conflicto NFC detectado';

  @override
  String get nfcConflictDescription => 'La carpeta de destino ya tiene una canción conectada a la misma etiqueta NFC.';

  @override
  String nfcTagId(Object nfcId) {
    return 'Etiqueta NFC: $nfcId...';
  }

  @override
  String get existingSongInFolder => 'Canción existente en carpeta:';

  @override
  String get whatWouldYouLikeToDo => '¿Qué le gustaría hacer?';

  @override
  String get moveWithoutNfc => 'Mover/Copiar sin NFC';

  @override
  String get replaceNfcConnection => 'Reemplazar conexión NFC';

  @override
  String get showAudioControlsOnLockscreen => 'Mostrar controles de audio en la pantalla de bloqueo';

  @override
  String get connectNfc => 'Conectar NFC';

  @override
  String get disconnectNfc => 'Desconectar NFC';

  @override
  String get shufflePlayback => 'Aleatorio';

  @override
  String get loopPlaylist => 'Repetir lista';

  @override
  String get nfcTagMode => 'Acción de la etiqueta';

  @override
  String get nfcTagModeToggle => 'Reproducir/pausar';

  @override
  String get nfcTagModeToggleDescription => 'Cada escaneo alterna entre reproducir y pausar.';

  @override
  String get nfcTagModeNextTrack => 'Siguiente pista';

  @override
  String get nfcTagModeNextTrackDescription => 'Cada escaneo reproduce la siguiente pista. La etiqueta de una canción la reinicia.';

  @override
  String get nfcTagModePlayWhilePresent => 'Reproducir mientras esté la etiqueta';

  @override
  String get nfcTagModePlayWhilePresentDescription => 'Colocar la etiqueta reproduce, retirarla pausa.';

  @override
  String get folderHasNoSongs => 'La carpeta no tiene canciones para reproducir';

  @override
  String get nfcAlreadyConnectedToFolder => 'Esta etiqueta NFC ya está conectada a la carpeta:';

  @override
  String get nfcAlreadyConnectedToSongInFolder => 'Esta etiqueta NFC ya está conectada a una canción en esta carpeta:';

  @override
  String filesAdded(Object count) {
    return '$count archivos de audio añadidos';
  }

  @override
  String get scanNfcForFolder => 'Escanear etiqueta NFC para carpeta';

  @override
  String get holdNfcTagNearDevice => 'Acerque una etiqueta NFC a su dispositivo para conectarla a esta carpeta.';

  @override
  String get folderNfcConnected => 'Etiqueta NFC conectada a carpeta';

  @override
  String get sleepTimer => 'Temporizador de sueño';

  @override
  String get sleepTimerDuration => 'Duración';

  @override
  String sleepTimerMinutes(Object minutes) {
    return '$minutes min';
  }

  @override
  String get autoSleepTimer => 'Activar automáticamente';

  @override
  String get autoSleepTimerDescription => 'Iniciar temporizador de sueño automáticamente al reproducir';

  @override
  String get restrictToHours => 'Solo durante ciertas horas';

  @override
  String get sleepTimerFrom => 'Desde';

  @override
  String get sleepTimerTo => 'Hasta';

  @override
  String sleepTimerRemaining(Object time) {
    return 'Sueño: $time';
  }

  @override
  String get sleepTimerCancelled => 'Temporizador de sueño cancelado';

  @override
  String get quickConnectTagMode => 'Modo Conexión Rápida de Tag';

  @override
  String get quickConnectSelectFirst => 'Primero selecciona un archivo de audio o carpeta';

  @override
  String get addSubfolder => 'Añadir subcarpeta';

  @override
  String get noSubfoldersYet => 'Aún no hay subcarpetas. ¡Añade una!';

  @override
  String deleteGroupWarning(int subCount, int songCount) {
    return 'Esto eliminará $subCount subcarpeta(s) y $songCount canción/es.';
  }

  @override
  String get convertToGroup => 'Convertir en grupo';

  @override
  String get convertToGroupDescription => 'Tus canciones se moverán a una nueva subcarpeta. La carpeta se convierte en un grupo al que puedes añadir más subcarpetas.';

  @override
  String get subfolderName => 'Nombre de subcarpeta';

  @override
  String get convert => 'Convertir';

  @override
  String get play => 'Reproducir';

  @override
  String get pause => 'Pausa';

  @override
  String get moreActions => 'Más acciones';

  @override
  String get done => 'Listo';

  @override
  String get quickConnectHint => 'Toca un archivo de audio o una carpeta y luego acerca una etiqueta NFC a tu teléfono.';

  @override
  String quickConnectHoldTag(String name) {
    return 'Ahora acerca una etiqueta NFC a tu teléfono para conectar \"$name\".';
  }

  @override
  String audioFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos de audio',
      one: '1 archivo de audio',
      zero: 'Sin archivos de audio',
    );
    return '$_temp0';
  }

  @override
  String subfolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count subcarpetas',
      one: '1 subcarpeta',
    );
    return '$_temp0';
  }

  @override
  String get emptyStateTitle => 'Vamos a crear tu radio';

  @override
  String get figuresSection => 'Figuras';

  @override
  String get couldNotLoadFigures => 'No se pudieron cargar las figuras';

  @override
  String get figureFree => 'Gratis';

  @override
  String get figuresShowAll => 'Ver todas';

  @override
  String get aboutSection => 'Acerca de';

  @override
  String get backupSection => 'Copia de seguridad';

  @override
  String get exportBackup => 'Exportar datos';

  @override
  String get exportBackupDescription => 'Guardar archivos de audio y ajustes en un archivo ZIP';

  @override
  String get importBackup => 'Importar datos';

  @override
  String get importBackupDescription => 'Añadir archivos de audio y carpetas desde un archivo ZIP';

  @override
  String get creatingBackup => 'Creando copia de seguridad...';

  @override
  String get restoringBackup => 'Importando copia de seguridad...';

  @override
  String exportBackupSuccess(String location) {
    return 'Copia de seguridad guardada: $location';
  }

  @override
  String exportBackupFailed(String error) {
    return 'Error al exportar: $error';
  }

  @override
  String get importBackupTitle => '¿Importar copia de seguridad?';

  @override
  String get importBackupWarning => 'Las carpetas y archivos de audio de la copia de seguridad se añaden a tus datos existentes. No se elimina nada. Las etiquetas NFC ya conectadas se quedan con tus carpetas y archivos de audio existentes y no se conectan a los importados.';

  @override
  String importBackupSuccess(int folders, int songs) {
    return 'Se importaron $folders carpetas y $songs archivos de audio';
  }

  @override
  String importBackupTagsUnlinked(int count) {
    return '$count etiquetas NFC ya estaban en uso y no se conectaron';
  }

  @override
  String importBackupLimitReached(int folders, int songs) {
    return 'Límite de la versión gratuita alcanzado: no se importaron $folders carpetas ni $songs archivos de audio';
  }

  @override
  String importBackupFailed(String error) {
    return 'Error al importar: $error';
  }

  @override
  String get invalidBackupFile => 'El archivo seleccionado no es una copia de seguridad válida de NFC Radio.';

  @override
  String get exportPremiumRequired => 'Exportar tus datos es una función Premium. Actualiza a Premium para exportar todos los archivos de audio y ajustes.';

  @override
  String get exportSelectTitle => '¿Qué quieres exportar?';

  @override
  String get exportEverything => 'Todo';

  @override
  String get exportEverythingDescription => 'Todas las carpetas, archivos de audio y ajustes';

  @override
  String get exportButton => 'Exportar';

  @override
  String get nearbyShareSection => 'Compartir cerca';

  @override
  String get nearbySend => 'Enviar';

  @override
  String get nearbySendDescription => 'Enviar carpetas y archivos de audio a un dispositivo cercano';

  @override
  String get nearbyReceive => 'Recibir';

  @override
  String get nearbyReceiveDescription => 'Hacer visible este dispositivo para remitentes cercanos';

  @override
  String get nearbySendToDevice => 'Enviar a un dispositivo cercano';

  @override
  String get nearbySendTitle => 'Enviar';

  @override
  String get nearbySelectContent => '¿Qué quieres enviar?';

  @override
  String get nearbySelectHint => 'Las carpetas se envían con sus subcarpetas, etiquetas NFC y ajustes.';

  @override
  String nearbySelectionSummary(int folders, int songs) {
    return '$folders carpetas, $songs archivos de audio sueltos';
  }

  @override
  String nearbyFolderContent(int count) {
    return '$count archivos de audio';
  }

  @override
  String get nearbyNext => 'Siguiente';

  @override
  String get nearbyChooseDevice => 'Elige un dispositivo';

  @override
  String get nearbySearching => 'Buscando dispositivos cercanos…';

  @override
  String get nearbySearchHint => 'En el otro dispositivo, abre NFC Radio y elige Ajustes → Compartir cerca → Recibir.';

  @override
  String get nearbyViaWifi => 'Wi-Fi';

  @override
  String get nearbyViaWifiDirect => 'Wi-Fi Direct';

  @override
  String get nearbyWifiOff => 'El Wi-Fi está desactivado. Actívalo para encontrar dispositivos cercanos.';

  @override
  String get nearbyTurnOnWifi => 'Activar';

  @override
  String get nearbyWifiDirectUnsupported => 'Wi-Fi Direct requiere Android 13 o posterior. Ambos dispositivos deben estar en la misma red Wi-Fi.';

  @override
  String get nearbyWifiDirectNoPermission => 'Sin el permiso, solo se encuentran dispositivos en la misma red Wi-Fi.';

  @override
  String get nearbyGrantPermission => 'Permitir';

  @override
  String get nearbyWifiDirectFailed => 'No se pudo iniciar Wi-Fi Direct. Los dispositivos en la misma red Wi-Fi se siguen encontrando.';

  @override
  String get nearbyPermissionTitle => 'Compartir sin red Wi-Fi';

  @override
  String get nearbyPermissionText => 'Para compartir sin una red Wi-Fi común, NFC Radio usa Wi-Fi Direct. Android exige para ello el permiso «Dispositivos cercanos». NFC Radio no usa tu ubicación.';

  @override
  String get nearbyNotNow => 'Ahora no';

  @override
  String get nearbyContinue => 'Continuar';

  @override
  String get nearbyPreparing => 'Preparando…';

  @override
  String nearbyConnecting(String device) {
    return 'Conectando con $device…';
  }

  @override
  String nearbyConnectingWifiDirect(String device) {
    return 'Conectando con $device por Wi-Fi Direct…';
  }

  @override
  String nearbyWaitingForAccept(String device) {
    return 'Esperando a que $device acepte…';
  }

  @override
  String get nearbyVerificationCode => 'Código de verificación';

  @override
  String get nearbyCompareCode => 'Comprueba que el otro dispositivo muestre el mismo código.';

  @override
  String nearbySending(String device) {
    return 'Enviando a $device…';
  }

  @override
  String nearbyProgress(String done, String total) {
    return '$done de $total';
  }

  @override
  String get nearbySent => 'Enviado';

  @override
  String get nearbySendFailed => 'Error al enviar';

  @override
  String get nearbyReceiveFailed => 'Error al recibir';

  @override
  String nearbyResultMerged(int count, String folder) {
    return '$count archivos de audio añadidos a «$folder»';
  }

  @override
  String nearbyResultDuplicates(int count) {
    return '$count archivos de audio ya estaban en la carpeta';
  }

  @override
  String get nearbyErrorDeclined => 'El otro dispositivo lo rechazó.';

  @override
  String get nearbyErrorBusy => 'El otro dispositivo está ocupado con otra transferencia.';

  @override
  String get nearbyErrorTimeout => 'El otro dispositivo no responde.';

  @override
  String get nearbyErrorVersion => 'El otro dispositivo usa una versión incompatible de NFC Radio. Actualiza ambas apps.';

  @override
  String get nearbyErrorTooLarge => 'El contenido es demasiado grande.';

  @override
  String get nearbyErrorNoSpace => 'No hay suficiente espacio libre en el dispositivo receptor.';

  @override
  String get nearbyErrorConnect => 'No se pudo conectar con el otro dispositivo.';

  @override
  String get nearbyErrorTransfer => 'La transferencia se interrumpió.';

  @override
  String get nearbyErrorImport => 'No se pudieron importar los datos recibidos.';

  @override
  String get nearbyErrorCancelled => 'La transferencia se canceló.';

  @override
  String get nearbyReceiveTitle => 'Recibir';

  @override
  String nearbyVisibleAs(String name) {
    return 'Visible como $name';
  }

  @override
  String get nearbyRename => 'Cambiar nombre del dispositivo';

  @override
  String get nearbyDeviceName => 'Nombre del dispositivo';

  @override
  String get nearbyWaitingForSender => 'Esperando a un remitente…';

  @override
  String get nearbyReceiveHint => 'En el otro dispositivo, abre NFC Radio, elige Ajustes → Compartir cerca → Enviar y selecciona este dispositivo.';

  @override
  String get nearbyLanVisible => 'Visible en la red Wi-Fi';

  @override
  String get nearbyLanNotVisible => 'No visible en la red Wi-Fi';

  @override
  String get nearbyWifiDirectActive => 'Visible por Wi-Fi Direct';

  @override
  String get nearbyVisibilityEnded => 'Este dispositivo ya no es visible.';

  @override
  String get nearbyBeVisibleAgain => 'Volver a ser visible';

  @override
  String nearbyReceiving(String device) {
    return 'Recibiendo de $device…';
  }

  @override
  String get nearbyImporting => 'Importando…';

  @override
  String get nearbyReceived => 'Recibido';

  @override
  String nearbyOfferTitle(String device) {
    return '$device quiere enviarte';
  }

  @override
  String nearbyOfferStats(int songs, int tags, String size) {
    return '$songs archivos de audio, $tags etiquetas NFC, $size';
  }

  @override
  String nearbyOfferMore(int count) {
    return 'y $count más';
  }

  @override
  String get nearbyOfferTagNote => 'Las etiquetas NFC que ya se usan en este dispositivo mantienen su conexión actual.';

  @override
  String get nearbyImportAsNewFolder => 'Importar como carpeta nueva';

  @override
  String get nearbyAddToFolder => 'Añadir a una carpeta existente';

  @override
  String nearbyOfferLimitPreview(int folders, int songs) {
    return 'Versión gratuita: no se importarán $folders carpetas y $songs archivos de audio.';
  }

  @override
  String get nearbyAccept => 'Aceptar';

  @override
  String get nearbyDecline => 'Rechazar';

  @override
  String get nearbySharedSongsFolder => 'Archivos de audio compartidos';

  @override
  String nearbyOfferMergeLimitPreview(int songs) {
    return 'Versión gratuita: hasta $songs archivos de audio no se añadirán.';
  }

  @override
  String get nearbyTrustedDevice => 'Dispositivo de confianza';

  @override
  String get nearbyTrustedNoCode => 'Ya has compartido con este dispositivo. No hace falta comparar un código.';

  @override
  String get nearbyIdentityChanged => 'Este dispositivo tiene una identidad distinta a la de la última vez, por ejemplo tras reinstalar NFC Radio. Compara el código con cuidado.';

  @override
  String get nearbyTrustedDevicesTitle => 'Dispositivos de confianza';

  @override
  String get nearbyTrustedDevicesEmpty => 'Aún no hay dispositivos de confianza. Se recuerdan tras compartir con éxito.';

  @override
  String get nearbyTrustedDevicesHint => 'Con estos dispositivos no hace falta comparar el código. Aun así, cada envío debe aceptarse.';

  @override
  String get nearbyForget => 'Olvidar';

  @override
  String get audiobookChaptersTitle => 'Capítulos encontrados';

  @override
  String audiobookChaptersMessage(Object count, Object title) {
    return '«$title» tiene $count capítulos. ¿Añadir cada capítulo como un archivo de audio independiente?';
  }

  @override
  String get keepAsOneFile => 'Mantener como un archivo';

  @override
  String get splitIntoChapters => 'Dividir en capítulos';

  @override
  String get splittingChapters => 'Dividiendo en capítulos…';

  @override
  String get splitChaptersFailed => 'No se pudo dividir el archivo en capítulos. Se añadió como un solo archivo.';
}
