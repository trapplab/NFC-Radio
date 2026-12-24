import 'dart:io';
import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:uuid/uuid.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:collection/collection.dart';
import 'nfc/nfc_music_mapping.dart';
import 'nfc/nfc_service.dart';
import 'audio/music_player.dart';
import 'audio/player_widget.dart';
import 'audio/sleep_timer_service.dart';
import 'storage/song.dart';
import 'storage/folder.dart';
import 'storage/song_files.dart';
import 'storage/storage_service.dart';
import 'lockscreen/dimmed_mode_service.dart';
import 'lockscreen/dimmed_mode_wrapper.dart';
import 'config/update_service.dart';
import 'config/config.dart';
import 'iap/iap_service.dart';
import 'models/external_audio_file.dart';
import 'services/audio_intent_service.dart';
import 'services/github_audio_service.dart';
import 'services/backup_service.dart';
import 'services/data_reload.dart';
import 'share/nearby_share_service.dart';
import 'share/ui/share_receive_page.dart';
import 'share/ui/share_send_page.dart';
import 'models/github_audio_folder.dart';
import 'config/settings_provider.dart';
import 'config/theme_provider.dart';
import 'config/color_chooser.dart';
import 'config/social_icon_bar.dart';
import 'config/figures_gallery.dart';
import 'config/settings_section_header.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';
import 'tutorial/tutorial_service.dart';
import 'tutorial/tutorial_steps.dart';
import 'l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await WakelockPlus.enable();

  // Initialize audio intent service
  AudioIntentService().initialize();

  // Initialize storage service first
  try {
    debugPrint('🚀 Initializing StorageService...');
    await StorageService.instance.initialize();
    debugPrint('✅ StorageService initialized successfully');
  } catch (e, stackTrace) {
    debugPrint('❌ Failed to initialize StorageService: $e');
    debugPrint('❌ Stack trace: $stackTrace');
    // Continue without storage - app will work in memory-only mode
  }

  runApp(const NFCJukeboxApp());
}

class NFCJukeboxApp extends StatelessWidget {
  const NFCJukeboxApp({super.key, this.locale});

  /// Forces the app language instead of the device language.
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => NFCMusicMappingProvider()),
        ChangeNotifierProvider(create: (_) => SongProvider()),
        ChangeNotifierProvider(create: (_) => FolderProvider()),
        ChangeNotifierProvider(create: (_) => MusicPlayer()),
        ChangeNotifierProvider(create: (_) => DimmedModeService()),
        ChangeNotifierProvider(create: (_) => NFCService()),
        ChangeNotifierProvider.value(value: IAPService.instance),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => SleepTimerService()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => NearbyShareService()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          final colorScheme = ColorScheme.fromSeed(
            seedColor: themeProvider.bannerColor,
            brightness: themeProvider.isDark
                ? Brightness.dark
                : Brightness.light,
          );
          return MaterialApp(
            title: 'NFC Radio',
            theme: ThemeData(
              colorScheme: colorScheme,
              useMaterial3: true,
              appBarTheme: AppBarTheme(
                backgroundColor: themeProvider.bannerColor,
                foregroundColor: Colors.white,
                centerTitle: false,
              ),
              cardTheme: CardThemeData(
                elevation: 0,
                margin: EdgeInsets.zero,
                color: colorScheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              snackBarTheme: const SnackBarThemeData(
                behavior: SnackBarBehavior.floating,
              ),
              bottomSheetTheme: const BottomSheetThemeData(
                showDragHandle: true,
              ),
            ),
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            onGenerateTitle: (context) =>
                AppLocalizations.of(context)!.appTitle,
            home: DimmedModeWrapper(child: const NFCJukeboxHomePage()),
          );
        },
      ),
    );
  }
}

class NFCJukeboxHomePage extends StatefulWidget {
  const NFCJukeboxHomePage({super.key});

  @override
  State<NFCJukeboxHomePage> createState() => _NFCJukeboxHomePageState();
}

class _NFCJukeboxHomePageState extends State<NFCJukeboxHomePage>
    with WidgetsBindingObserver {
  StreamSubscription<String>? _nfcMessageSubscription;
  String _appVersion = '';
  List<GitHubAudioFolder>? _githubFolders;
  bool _isLoadingGithubFolders = false;
  bool _initializationStarted = false;

  // Quick Connect Tag Mode
  bool _quickConnectMode = false;
  String? _quickConnectSelectedSongId;
  String? _quickConnectSelectedFolderId;
  final Set<String> _quickConnectFlashSuccessIds = {};
  VoidCallback? _quickConnectNfcListener;
  NFCService? _nfcServiceRef;
  DimmedModeService? _dimmedModeServiceRef;
  bool _isHandlingQuickConnect = false;

  // Global keys for tutorial
  final GlobalKey _addFolderButtonKey = GlobalKey();
  final GlobalKey _addSongButtonKey = GlobalKey();
  final GlobalKey _attachFileButtonKey = GlobalKey();
  final GlobalKey _nfcAreaKey = GlobalKey();
  final GlobalKey _settingsMenuKey = GlobalKey();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Get app version
    _getAppVersion();

    // Initialize IAP service for Google Play flavor
    // For other flavors, this sets isPremium=true (unlimited access)
    if (AppConfig.isGooglePlayRelease) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (mounted) {
          await IAPService.instance.initialize();
        }
      });
    }

    // Automatic update check on startup
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkForUpdates(manual: false);
      _fetchGithubFolders();
    });

    // Initialize tutorial service and show tutorial if needed
    _initializeTutorial();

    debugPrint('🚀 ===== APP INITIALIZATION STARTED =====');
    debugPrint('🚀 Timestamp: ${DateTime.now()}');

    debugPrint('🚀 ===== APP INITIALIZATION COMPLETED =====');
  }

  Future<void> _fetchGithubFolders() async {
    if (_isLoadingGithubFolders) return;
    setState(() {
      _isLoadingGithubFolders = true;
    });
    try {
      final folders = await GitHubAudioService.fetchFolders();
      if (mounted) {
        setState(() {
          _githubFolders = folders;
          _isLoadingGithubFolders = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching GitHub folders: $e');
      if (mounted) {
        setState(() {
          _isLoadingGithubFolders = false;
        });
      }
    }
  }

  void _showImportConfirmation(
    BuildContext context,
    GitHubAudioFolder githubFolder,
  ) {
    final locale = Localizations.localeOf(context).toString();
    final localization = githubFolder.getLocalization(locale);
    final l10n = AppLocalizations.of(context)!;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          l10n.importQuestion(localization?.title ?? githubFolder.folderName),
        ),
        content: Text(l10n.importDescription(localization?.files.length ?? 0)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _importGithubFolder(githubFolder);
            },
            child: Text(l10n.importButton),
          ),
        ],
      ),
    );
  }

  /// Format bytes into human-readable format (KB, MB, GB)
  String _formatBytes(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    } else if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } else {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    }
  }

  Future<void> _importGithubFolder(GitHubAudioFolder githubFolder) async {
    final locale = Localizations.localeOf(context).toString();
    final localization = githubFolder.getLocalization(locale);
    if (localization == null) return;

    final folderProvider = Provider.of<FolderProvider>(context, listen: false);
    final songProvider = Provider.of<SongProvider>(context, listen: false);

    if (folderProvider.isFolderLimitReached()) {
      folderProvider.showFolderLimitDialog(context);
      return;
    }

    // Show progress dialog with file counter and size
    int currentFile = 0;
    final totalFiles = localization.files.length;
    int downloadedBytes = 0;
    StateSetter? dialogSetState;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          dialogSetState = setState;
          return AlertDialog(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(AppLocalizations.of(context)!.downloadingAudioFiles),
                const SizedBox(height: 8),
                Text(
                  '$currentFile / $totalFiles',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Downloaded: ${_formatBytes(downloadedBytes)}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          );
        },
      ),
    );

    try {
      final List<String> songIds = [];
      final List<String> failedFiles = [];

      for (final githubFile in localization.files) {
        try {
          currentFile++;
          if (mounted && dialogSetState != null) {
            dialogSetState!(() {}); // Update progress
          }
          final result = await GitHubAudioService.downloadAudioFile(
            githubFolder.folderName,
            githubFile.name,
          );
          downloadedBytes += result.sizeBytes;

          if (mounted && dialogSetState != null) {
            dialogSetState!(() {}); // Update progress with size
          }

          final song = Song(
            id: const Uuid().v4(),
            title: githubFile.title,
            filePath: result.path,
          );
          songProvider.addSong(song);
          songIds.add(song.id);
        } catch (e) {
          debugPrint('⚠️ Failed to download ${githubFile.name}: $e');
          failedFiles.add(githubFile.title);
        }
      }

      if (songIds.isNotEmpty) {
        final folder = Folder(
          id: const Uuid().v4(),
          name: localization.title,
          songIds: songIds,
          isExpanded: true,
        );
        folderProvider.addFolder(folder);
        _initializeTutorial();

        // Show settings tutorial after import if it's the first time
        if (TutorialService.instance.shouldShowSettingsTutorial) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final targets = createTutorialTargets(
              context: context,
              settingsMenuKey: _settingsMenuKey,
            );
            if (targets.isNotEmpty) {
              showTutorial(
                context: context,
                targets: targets,
                onFinish: () =>
                    TutorialService.instance.markSettingsTutorialShown(),
                onSkip: () =>
                    TutorialService.instance.markSettingsTutorialShown(),
              );
            }
          });
        }
      }

      if (mounted) {
        Navigator.pop(context); // Close progress dialog
        final l10n = AppLocalizations.of(context)!;

        if (failedFiles.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.importSuccess(localization.title))),
          );
        } else if (songIds.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.importFailed(localization.title)),
              backgroundColor: Colors.red,
            ),
          );
        } else {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(l10n.partialImport),
              content: Text(
                '${l10n.importedFiles(songIds.length, failedFiles.length)}\n\n${failedFiles.join(', ')}',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l10n.ok),
                ),
              ],
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close progress dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.failedToImport(e.toString()),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _getAppVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      setState(() {
        _appVersion = packageInfo.version;
      });
    } catch (e) {
      debugPrint('Error getting app version: $e');
      setState(() {
        _appVersion = 'Unknown';
      });
    }
  }

  Future<void> _checkForUpdates({bool manual = true}) async {
    if (!AppConfig.isGitHubRelease) {
      return;
    }

    try {
      if (!mounted) return;
      await UpdateService.checkGithubUpdate(
        context,
        'trapplab',
        'NFC-Radio',
        manual: manual,
      );
    } catch (e) {
      debugPrint('⚠️ Update check failed: $e');
      if (manual && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.updateCheckFailed(e.toString()),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Check if we're running in a test environment
  bool _isTestEnvironment() {
    return Platform.environment.containsKey('FLUTTER_TEST') ||
        Platform.environment.containsKey('DART_VM_OPTIONS');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Listen to NFC service messages
    _nfcMessageSubscription?.cancel();
    final nfcService = Provider.of<NFCService>(context, listen: false);
    _nfcMessageSubscription = nfcService.messages.listen((message) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });

    // Set up Quick Connect NFC listener (once)
    if (_quickConnectNfcListener == null) {
      _nfcServiceRef = nfcService;
      _quickConnectNfcListener = () {
        if (!_quickConnectMode) return;
        if (!nfcService.isProcessingTag) return;
        if (_isHandlingQuickConnect) return;
        final uuid = nfcService.currentNfcUuid;
        if (uuid == null) return;
        _isHandlingQuickConnect = true;
        _handleQuickConnectNfcScan(
          uuid,
        ).whenComplete(() => _isHandlingQuickConnect = false);
      };
      nfcService.addListener(_quickConnectNfcListener!);
    }

    // Locking the screen ends Quick Connect, so tags play music again
    _dimmedModeServiceRef ??= Provider.of<DimmedModeService>(
      context,
      listen: false,
    )..addListener(_onDimmedModeChanged);

    // Initialize providers after first frame to ensure context is available
    if (!_initializationStarted) {
      _initializationStarted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;

        try {
          final songProvider = Provider.of<SongProvider>(
            context,
            listen: false,
          );
          final folderProvider = Provider.of<FolderProvider>(
            context,
            listen: false,
          );
          final mappingProvider = Provider.of<NFCMusicMappingProvider>(
            context,
            listen: false,
          );
          final musicPlayer = Provider.of<MusicPlayer>(context, listen: false);
          final nfcService = Provider.of<NFCService>(context, listen: false);
          final settingsProvider = Provider.of<SettingsProvider>(
            context,
            listen: false,
          );
          final sleepTimerService = Provider.of<SleepTimerService>(
            context,
            listen: false,
          );

          // Wire up sleep timer with music player
          sleepTimerService.setMusicPlayer(musicPlayer);

          // Listen for playback state changes to manage sleep timer
          musicPlayer.addListener(() {
            if (musicPlayer.isPlaying && !sleepTimerService.isActive) {
              // Auto-start sleep timer if enabled
              if (sleepTimerService.shouldAutoEnable(
                autoEnabled: settingsProvider.autoSleepTimerEnabled,
                restrictHours: settingsProvider.autoSleepTimerRestrictHours,
                startHour: settingsProvider.autoSleepTimerStartHour,
                endHour: settingsProvider.autoSleepTimerEndHour,
              )) {
                final duration = settingsProvider.sleepTimerDurationMinutes == 0
                    ? const Duration(seconds: 10)
                    : Duration(
                        minutes: settingsProvider.sleepTimerDurationMinutes,
                      );
                sleepTimerService.start(duration);
              }
            } else if (musicPlayer.isPlaying && sleepTimerService.isActive) {
              // Resume timer if it was paused
              sleepTimerService.resume();
            } else if (musicPlayer.isPaused && sleepTimerService.isActive) {
              sleepTimerService.pause();
            } else if (musicPlayer.isStopped && sleepTimerService.isActive) {
              sleepTimerService.cancel();
            }
          });

          // Re-evaluate sleep timer when settings change
          settingsProvider.addListener(() {
            if (!sleepTimerService.isActive || !musicPlayer.isPlaying) return;
            final shouldBeActive = sleepTimerService.shouldAutoEnable(
              autoEnabled: settingsProvider.autoSleepTimerEnabled,
              restrictHours: settingsProvider.autoSleepTimerRestrictHours,
              startHour: settingsProvider.autoSleepTimerStartHour,
              endHour: settingsProvider.autoSleepTimerEndHour,
            );
            if (!shouldBeActive) {
              sleepTimerService.cancel();
            }
          });

          // Set callback for position changes to persist in song
          musicPlayer.onPositionChangedCallback = (position) {
            if (musicPlayer.currentSong != null) {
              songProvider.updateSongPosition(
                musicPlayer.currentSong!.id,
                position.inMilliseconds,
              );
            }
          };

          // Set callback for playlist position changes to persist in folder
          musicPlayer.onPlaylistPositionChanged =
              (folderId, songIndex, positionMs) {
                folderProvider.updateFolderPlaybackState(
                  folderId,
                  lastPlayedSongIndex: songIndex,
                  lastPlayedPositionMs: positionMs,
                );
              };

          if (!songProvider.isInitialized ||
              !folderProvider.isInitialized ||
              !settingsProvider.isInitialized) {
            debugPrint('🔄 Initializing providers with persisted data...');

            // Ensure StorageService is initialized before initializing providers
            if (!StorageService.instance.isInitialized) {
              debugPrint('⏳ StorageService not ready yet, waiting...');
              await StorageService.instance.initialize();
              debugPrint('✅ StorageService now ready');
            }

            // Initialize providers in parallel
            await Future.wait([
              songProvider.initialize(),
              folderProvider.initialize(),
              mappingProvider.initialize(),
              settingsProvider.initialize(),
            ]);

            // Sync mappings with songs to ensure consistency
            mappingProvider.syncWithSongs(songProvider.songs);

            // Set providers for NFCService after initialization
            nfcService.setProviders(
              mappingProvider: mappingProvider,
              songProvider: songProvider,
              folderProvider: folderProvider,
              musicPlayer: musicPlayer,
            );

            // Songs that older versions shared between folders become
            // independent copies; NFC already works while files are copied
            final separated = await folderProvider.separateSharedSongs(
              songProvider,
            );
            if (separated.isNotEmpty) {
              mappingProvider.syncWithSongs(songProvider.songs);
            }

            debugPrint('✅ All providers initialized successfully');
            debugPrint('📊 Songs loaded: ${songProvider.songs.length}');
            debugPrint('📊 Folders loaded: ${folderProvider.folders.length}');
            debugPrint(
              '📊 Mappings loaded: ${mappingProvider.mappings.length}',
            );

            // Show success message if we loaded existing data
            if (mounted &&
                (songProvider.songs.isNotEmpty ||
                    folderProvider.folders.isNotEmpty ||
                    mappingProvider.mappings.isNotEmpty)) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(AppLocalizations.of(context)!.loadedData),
                  backgroundColor: Colors.green,
                  duration: const Duration(seconds: 3),
                ),
              );
            } else if (mounted) {
              debugPrint(
                'ℹ️ No existing data found. A default folder should have been created.',
              );
            }
          }
        } catch (e, stackTrace) {
          debugPrint('❌ Failed to initialize providers: $e');
          debugPrint('❌ Stack trace: $stackTrace');

          // Show error message to user (only in non-test environments)
          if (mounted && !_isTestEnvironment()) {
            try {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(AppLocalizations.of(context)!.failedToLoadData),
                  backgroundColor: Colors.orange,
                  duration: const Duration(seconds: 5),
                ),
              );
            } catch (contextError) {
              debugPrint('⚠️ Could not show error message: $contextError');
            }
          }
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nfcMessageSubscription?.cancel();
    if (_quickConnectNfcListener != null) {
      _nfcServiceRef?.removeListener(_quickConnectNfcListener!);
    }
    _dimmedModeServiceRef?.removeListener(_onDimmedModeChanged);
    super.dispose();
  }

  void _onDimmedModeChanged() {
    if (_dimmedModeServiceRef?.isDimmed == true && _quickConnectMode) {
      _toggleQuickConnectMode();
    }
  }

  Future<void> _handleQuickConnectNfcScan(String uuid) async {
    if (!mounted) return;

    final songProvider = Provider.of<SongProvider>(context, listen: false);
    final folderProvider = Provider.of<FolderProvider>(context, listen: false);
    final mappingProvider = Provider.of<NFCMusicMappingProvider>(
      context,
      listen: false,
    );
    final l10n = AppLocalizations.of(context)!;

    if (_quickConnectSelectedSongId == null &&
        _quickConnectSelectedFolderId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.quickConnectSelectFirst),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Find conflicts: tag already assigned to another song or folder
    Song? conflictingSong;
    Folder? conflictingFolder;

    for (final s in songProvider.songs) {
      if (s.connectedNfcUuid == uuid && s.id != _quickConnectSelectedSongId) {
        conflictingSong = s;
        break;
      }
    }
    for (final f in folderProvider.folders) {
      if (f.connectedNfcUuid == uuid && f.id != _quickConnectSelectedFolderId) {
        conflictingFolder = f;
        break;
      }
    }

    bool shouldConnect = true;

    if (conflictingSong != null && mounted) {
      shouldConnect =
          await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text(l10n.nfcTagAlreadyConnected),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.nfcAlreadyConnectedTo),
                  const SizedBox(height: 8),
                  Text(
                    '"${conflictingSong!.title}"',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(l10n.replaceConnectionQuestion),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: Text(l10n.keepExisting),
                ),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: Text(l10n.replaceConnection),
                ),
              ],
            ),
          ) ??
          false;

      if (shouldConnect) {
        songProvider.disconnectSongFromNfc(conflictingSong.id);
        mappingProvider.removeMapping(conflictingSong.id);
      }
    }

    if (conflictingFolder != null && shouldConnect && mounted) {
      shouldConnect =
          await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text(l10n.nfcTagAlreadyConnected),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.nfcAlreadyConnectedToFolder),
                  const SizedBox(height: 8),
                  Text(
                    '"${conflictingFolder!.name}"',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(l10n.replaceConnectionQuestion),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: Text(l10n.keepExisting),
                ),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: Text(l10n.replaceConnection),
                ),
              ],
            ),
          ) ??
          false;

      if (shouldConnect) {
        folderProvider.disconnectFolderFromNfc(conflictingFolder.id);
      }
    }

    if (!shouldConnect || !mounted) return;

    // Connect and flash success
    if (_quickConnectSelectedSongId != null) {
      final songId = _quickConnectSelectedSongId!;
      songProvider.connectSongToNfc(songId, uuid);
      mappingProvider.removeMapping(songId);
      mappingProvider.addMapping(
        NFCMusicMapping(nfcUuid: uuid, songId: songId),
      );
      setState(() {
        _quickConnectFlashSuccessIds.add(songId);
        _quickConnectSelectedSongId = null;
      });
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) {
          setState(() => _quickConnectFlashSuccessIds.remove(songId));
        }
      });
    } else if (_quickConnectSelectedFolderId != null) {
      final folderId = _quickConnectSelectedFolderId!;
      folderProvider.connectFolderToNfc(folderId, uuid);
      setState(() {
        _quickConnectFlashSuccessIds.add(folderId);
        _quickConnectSelectedFolderId = null;
      });
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) {
          setState(() => _quickConnectFlashSuccessIds.remove(folderId));
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      // Save current playback position when app goes to background
      final musicPlayer = Provider.of<MusicPlayer>(context, listen: false);
      musicPlayer.saveCurrentPosition();
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      // The NFC reader is off while the app is in the background (or the
      // screen is off), so a placed tag can't be watched. Stop watching
      // instead of pausing; Android rediscovers the tag when we come back.
      Provider.of<NFCService>(
        context,
        listen: false,
      ).stopTagPresenceMonitoring();
    }
  }

  @override
  Widget build(BuildContext context) {
    final nfcService = Provider.of<NFCService>(context);
    final musicPlayer = Provider.of<MusicPlayer>(context);
    final songProvider = Provider.of<SongProvider>(context);
    final iapService = Provider.of<IAPService>(context);

    return Scaffold(
      key: _scaffoldKey,
      endDrawer: Drawer(
        child: Consumer<SettingsProvider>(
          builder: (context, settings, child) {
            return ListView(
              padding: EdgeInsets.zero,
              children: [
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                    child: Row(
                      children: [
                        Icon(
                          Icons.settings,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          AppLocalizations.of(context)!.settingsTitle,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(),
                SettingsSectionHeader(
                  AppLocalizations.of(context)!.audioPacksTitle,
                ),
                if (_isLoadingGithubFolders)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_githubFolders == null || _githubFolders!.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      children: [
                        Text(
                          AppLocalizations.of(context)!.couldNotLoadTemplates,
                        ),
                        TextButton(
                          onPressed: _fetchGithubFolders,
                          child: Text(AppLocalizations.of(context)!.retry),
                        ),
                      ],
                    ),
                  )
                else
                  ExpansionTile(
                    title: Text(
                      AppLocalizations.of(context)!.audioStarterPacks,
                    ),
                    leading: const Icon(Icons.cloud_download),
                    children: _githubFolders!.map((githubFolder) {
                      final locale = Localizations.localeOf(context).toString();
                      final localization = githubFolder.getLocalization(locale);
                      return ListTile(
                        title: Text(
                          localization?.title ?? githubFolder.folderName,
                        ),
                        subtitle: Text(localization?.description ?? ''),
                        onTap: () =>
                            _showImportConfirmation(context, githubFolder),
                      );
                    }).toList(),
                  ),
                SwitchListTile(
                  secondary: const Icon(Icons.audio_file_outlined),
                  title: Text(AppLocalizations.of(context)!.browseAudioOnly),
                  subtitle: Text(
                    settings.filterAudioOnly
                        ? AppLocalizations.of(context)!.filterAudio
                        : AppLocalizations.of(context)!.filterAll,
                  ),
                  value: settings.filterAudioOnly,
                  onChanged: (value) {
                    settings.setFilterAudioOnly(value);
                  },
                ),
                SettingsSectionHeader(
                  AppLocalizations.of(context)!.playbackOptions,
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.screen_lock_portrait_outlined),
                  title: Text(AppLocalizations.of(context)!.useKioskMode),
                  subtitle: Text(
                    AppLocalizations.of(context)!.requiresSystemAlertPermission,
                  ),
                  value: settings.useSystemOverlay,
                  onChanged: (value) {
                    settings.setUseSystemOverlay(value);
                  },
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.lock_outline),
                  title: Text(
                    AppLocalizations.of(context)!.showAudioControlsOnLockscreen,
                  ),
                  value: settings.showAudioControlsOnLockscreen,
                  onChanged: (value) {
                    settings.setShowAudioControlsOnLockscreen(value);
                  },
                ),
                ExpansionTile(
                  title: Text(AppLocalizations.of(context)!.sleepTimer),
                  leading: const Icon(Icons.bedtime),
                  children: [
                    ListTile(
                      title: Text(
                        AppLocalizations.of(context)!.sleepTimerDuration,
                      ),
                      trailing: DropdownButton<int>(
                        value: settings.sleepTimerDurationMinutes,
                        onChanged: (value) {
                          if (value != null) {
                            settings.setSleepTimerDurationMinutes(value);
                            final sleepTimer = Provider.of<SleepTimerService>(
                              context,
                              listen: false,
                            );
                            if (sleepTimer.isActive) {
                              final duration = value == 0
                                  ? const Duration(seconds: 10)
                                  : Duration(minutes: value);
                              sleepTimer.start(duration);
                            }
                          }
                        },
                        items: [5, 10, 15, 30, 45, 60, 90].map((minutes) {
                          return DropdownMenuItem<int>(
                            value: minutes,
                            child: Text(
                              AppLocalizations.of(
                                context,
                              )!.sleepTimerMinutes(minutes),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    SwitchListTile(
                      title: Text(AppLocalizations.of(context)!.autoSleepTimer),
                      subtitle: Text(
                        AppLocalizations.of(context)!.autoSleepTimerDescription,
                      ),
                      value: settings.autoSleepTimerEnabled,
                      onChanged: (value) {
                        settings.setAutoSleepTimerEnabled(value);
                      },
                    ),
                    if (settings.autoSleepTimerEnabled) ...[
                      SwitchListTile(
                        title: Text(
                          AppLocalizations.of(context)!.restrictToHours,
                        ),
                        value: settings.autoSleepTimerRestrictHours,
                        onChanged: (value) {
                          settings.setAutoSleepTimerRestrictHours(value);
                        },
                      ),
                      if (settings.autoSleepTimerRestrictHours) ...[
                        Builder(
                          builder: (context) {
                            final use24h = MediaQuery.of(
                              context,
                            ).alwaysUse24HourFormat;
                            String formatHour(int hour) {
                              if (use24h) {
                                return '${hour.toString().padLeft(2, '0')}:00';
                              }
                              final displayHour = hour == 0
                                  ? 12
                                  : (hour > 12 ? hour - 12 : hour);
                              final period = hour < 12 ? 'AM' : 'PM';
                              return '$displayHour:00 $period';
                            }

                            return Column(
                              children: [
                                ListTile(
                                  title: Text(
                                    AppLocalizations.of(
                                      context,
                                    )!.sleepTimerFrom,
                                  ),
                                  trailing: DropdownButton<int>(
                                    value: settings.autoSleepTimerStartHour,
                                    onChanged: (value) {
                                      if (value != null) {
                                        settings.setAutoSleepTimerStartHour(
                                          value,
                                        );
                                      }
                                    },
                                    items: List.generate(24, (hour) {
                                      return DropdownMenuItem<int>(
                                        value: hour,
                                        child: Text(formatHour(hour)),
                                      );
                                    }),
                                  ),
                                ),
                                ListTile(
                                  title: Text(
                                    AppLocalizations.of(context)!.sleepTimerTo,
                                  ),
                                  trailing: DropdownButton<int>(
                                    value: settings.autoSleepTimerEndHour,
                                    onChanged: (value) {
                                      if (value != null) {
                                        settings.setAutoSleepTimerEndHour(
                                          value,
                                        );
                                      }
                                    },
                                    items: List.generate(24, (hour) {
                                      return DropdownMenuItem<int>(
                                        value: hour,
                                        child: Text(formatHour(hour)),
                                      );
                                    }),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ],
                  ],
                ),
                const ColorChooser(),
                SettingsSectionHeader(
                  AppLocalizations.of(context)!.nearbyShareSection,
                ),
                ListTile(
                  leading: const Icon(Icons.send_outlined),
                  title: Text(AppLocalizations.of(context)!.nearbySend),
                  subtitle: Text(
                    AppLocalizations.of(context)!.nearbySendDescription,
                  ),
                  onTap: () => _openShareSend(context),
                ),
                ListTile(
                  leading: const Icon(Icons.wifi_tethering),
                  title: Text(AppLocalizations.of(context)!.nearbyReceive),
                  subtitle: Text(
                    AppLocalizations.of(context)!.nearbyReceiveDescription,
                  ),
                  onTap: () => _openShareReceive(context),
                ),
                SettingsSectionHeader(
                  AppLocalizations.of(context)!.backupSection,
                ),
                ListTile(
                  leading: const Icon(Icons.upload_file_outlined),
                  title: Text(AppLocalizations.of(context)!.exportBackup),
                  subtitle: Text(
                    AppLocalizations.of(context)!.exportBackupDescription,
                  ),
                  trailing:
                      AppConfig.isGooglePlayRelease && !iapService.isPremium
                      ? Icon(
                          Icons.workspace_premium_outlined,
                          color: Theme.of(context).colorScheme.primary,
                        )
                      : null,
                  onTap: () => _exportBackup(context),
                ),
                ListTile(
                  leading: const Icon(Icons.download_outlined),
                  title: Text(AppLocalizations.of(context)!.importBackup),
                  subtitle: Text(
                    AppLocalizations.of(context)!.importBackupDescription,
                  ),
                  onTap: () => _confirmImportBackup(context),
                ),
                SettingsSectionHeader(
                  AppLocalizations.of(context)!.figuresSection,
                ),
                const FiguresGallery(),
                SettingsSectionHeader(
                  AppLocalizations.of(context)!.aboutSection,
                ),
                const SocialIconBar(),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(AppLocalizations.of(context)!.appVersion),
                  subtitle: Text(
                    _appVersion.isNotEmpty ? 'v$_appVersion' : 'Loading...',
                  ),
                  trailing: AppConfig.isGitHubRelease
                      ? const Icon(Icons.refresh)
                      : null,
                  onTap: AppConfig.isGitHubRelease
                      ? () => _checkForUpdates(manual: true)
                      : null,
                ),
              ],
            );
          },
        ),
      ),
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.appTitle),
        actions: [
          // Upgrade info button (only for GP flavor when not premium)
          if (AppConfig.isGooglePlayRelease && !iapService.isPremium)
            IconButton(
              icon: const Icon(Icons.workspace_premium_outlined),
              onPressed: () => _showUpgradeDialog(context),
              tooltip: AppLocalizations.of(context)!.upgradeToPremium,
            ),
          IconButton(
            isSelected: _quickConnectMode,
            icon: const Icon(Icons.nfc_outlined),
            selectedIcon: Icon(
              Icons.nfc,
              color: Provider.of<ThemeProvider>(context).bannerColor,
            ),
            style: _quickConnectMode
                ? IconButton.styleFrom(backgroundColor: Colors.white)
                : null,
            onPressed: _toggleQuickConnectMode,
            tooltip: AppLocalizations.of(context)!.quickConnectTagMode,
          ),
          // Debug info button (debug only)
          if (kDebugMode)
            IconButton(
              icon: const Icon(Icons.bug_report),
              onPressed: () => _showDebugDialog(context),
              tooltip: AppLocalizations.of(context)!.debugInformation,
            ),
          // Storage debug button (debug only)
          if (kDebugMode)
            IconButton(
              icon: const Icon(Icons.storage),
              onPressed: () => _showStorageDebugDialog(context),
              tooltip: AppLocalizations.of(context)!.storageDebug,
            ),
          Builder(
            builder: (context) => IconButton(
              key: _settingsMenuKey,
              icon: const Icon(Icons.settings_outlined),
              onPressed: () {
                TutorialService.instance.markSettingsTutorialShown();
                Scaffold.of(context).openEndDrawer();
              },
              tooltip: AppLocalizations.of(context)!.settingsTitle,
            ),
          ),
        ],
      ),
      floatingActionButton:
          _quickConnectMode ||
              Provider.of<FolderProvider>(context).rootFolders.isEmpty
          ? null
          : FloatingActionButton.extended(
              key: _addFolderButtonKey,
              heroTag: 'add_folder_fab',
              onPressed: () {
                final folderProvider = Provider.of<FolderProvider>(
                  context,
                  listen: false,
                );
                if (folderProvider.isFolderLimitReached()) {
                  folderProvider.showFolderLimitDialog(context);
                } else {
                  _showAddFolderDialog(context, folderProvider);
                }
              },
              icon: const Icon(Icons.create_new_folder_outlined),
              label: Text(AppLocalizations.of(context)!.addNewFolder),
            ),
      bottomNavigationBar: nfcService.isInEditMode
          ? null
          : const SafeArea(top: false, child: PlayerWidget()),
      body: Column(
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.topCenter,
            child: _quickConnectMode
                ? _buildQuickConnectBanner(context)
                : const SizedBox(width: double.infinity),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(top: 8, bottom: 96),
              child: Column(
                children: [
                  // NFC Status Section (debug only)
                  if (kDebugMode)
                    Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: nfcService.isScanning
                              ? Colors.green
                              : Colors.grey,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          if (!nfcService.isNfcAvailable) ...[
                            Text(AppLocalizations.of(context)!.nfcNotAvailable),
                          ] else ...[
                            Text(
                              AppLocalizations.of(context)!.readyToScanNfc,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  nfcService.isScanning
                                      ? Icons.radio
                                      : Icons.radio_button_off,
                                  color: nfcService.isScanning
                                      ? Colors.green
                                      : Colors.grey,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  nfcService.isScanning
                                      ? AppLocalizations.of(
                                          context,
                                        )!.scanningForNfc
                                      : AppLocalizations.of(
                                          context,
                                        )!.scanningPaused,
                                  style: TextStyle(
                                    color: nfcService.isScanning
                                        ? Colors.green
                                        : Colors.orange,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            if (nfcService.currentNfcUuid != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                AppLocalizations.of(
                                  context,
                                )!.lastDetected(nfcService.currentNfcUuid!),
                                style: const TextStyle(fontSize: 12),
                                textAlign: TextAlign.center,
                              ),
                            ],
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                ElevatedButton(
                                  onPressed: nfcService.isScanning
                                      ? null
                                      : () {
                                          nfcService.startNfcSession();
                                        },
                                  child: Text(
                                    AppLocalizations.of(context)!.startScanning,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                ElevatedButton(
                                  onPressed: nfcService.isScanning
                                      ? () {
                                          nfcService.stopNfcSession();
                                        }
                                      : null,
                                  child: Text(
                                    AppLocalizations.of(context)!.stopScanning,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),

                  // Vertical ListView for folders
                  Consumer<FolderProvider>(
                    builder: (context, folderProvider, child) {
                      if (folderProvider.rootFolders.isEmpty) {
                        return _buildEmptyState(context, folderProvider);
                      }
                      return ReorderableListView.builder(
                        buildDefaultDragHandles: false,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: folderProvider.rootFolders.length,
                        proxyDecorator: (child, index, animation) => Material(
                          elevation: 6,
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                          child: child,
                        ),
                        itemBuilder: (context, index) {
                          final folder = folderProvider.rootFolders[index];
                          return _buildDraggableFolderWidget(
                            context,
                            folder,
                            folderProvider,
                            songProvider,
                            musicPlayer,
                            index,
                          );
                        },
                        onReorder: (oldIndex, newIndex) {
                          folderProvider.reorderFolders(oldIndex, newIndex);
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _toggleQuickConnectMode() {
    final nfcService = Provider.of<NFCService>(context, listen: false);
    setState(() {
      _quickConnectMode = !_quickConnectMode;
      if (!_quickConnectMode) {
        _quickConnectSelectedSongId = null;
        _quickConnectSelectedFolderId = null;
      }
    });
    nfcService.setEditMode(_quickConnectMode);
  }

  Widget _buildQuickConnectBanner(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;

    String? selectedName;
    if (_quickConnectSelectedSongId != null) {
      selectedName = Provider.of<SongProvider>(context, listen: false).songs
          .firstWhereOrNull((s) => s.id == _quickConnectSelectedSongId)
          ?.title;
    } else if (_quickConnectSelectedFolderId != null) {
      selectedName = Provider.of<FolderProvider>(context, listen: false).folders
          .firstWhereOrNull((f) => f.id == _quickConnectSelectedFolderId)
          ?.name;
    }
    final bool hasSelection = selectedName != null;

    return Material(
      color: hasSelection ? scheme.tertiaryContainer : scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Icon(
              hasSelection ? Icons.contactless : Icons.touch_app_outlined,
              color: hasSelection
                  ? scheme.onTertiaryContainer
                  : scheme.onPrimaryContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.quickConnectTagMode,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: hasSelection
                          ? scheme.onTertiaryContainer
                          : scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hasSelection
                        ? l10n.quickConnectHoldTag(selectedName)
                        : l10n.quickConnectHint,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: hasSelection
                          ? scheme.onTertiaryContainer
                          : scheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: _toggleQuickConnectMode,
              child: Text(l10n.done),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, FolderProvider folderProvider) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final bool hasPacks = _githubFolders != null && _githubFolders!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 48, 32, 16),
      child: Column(
        children: [
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.library_music_outlined,
              size: 56,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            l10n.emptyStateTitle,
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.noFoldersYet,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            key: _addFolderButtonKey,
            onPressed: () {
              if (folderProvider.isFolderLimitReached()) {
                folderProvider.showFolderLimitDialog(context);
              } else {
                _showAddFolderDialog(context, folderProvider);
              }
            },
            icon: const Icon(Icons.create_new_folder_outlined),
            label: Text(l10n.addNewFolder),
            style: FilledButton.styleFrom(minimumSize: const Size(220, 48)),
          ),
          if (hasPacks) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
              icon: const Icon(Icons.cloud_download_outlined),
              label: Text(l10n.audioStarterPacks),
              style: OutlinedButton.styleFrom(minimumSize: const Size(220, 48)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAddTile(
    BuildContext context, {
    Key? key,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      key: key,
      color: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              SizedBox(
                width: 32,
                child: Icon(icon, size: 20, color: scheme.primary),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAddSongGridTile(
    BuildContext context,
    SongProvider songProvider,
    String folderId,
  ) {
    final folderProvider = Provider.of<FolderProvider>(context, listen: false);
    final isFirstFolder =
        folderProvider.folders.isNotEmpty &&
        folderProvider.folders.first.id == folderId;

    return _buildAddTile(
      context,
      key: isFirstFolder ? _addSongButtonKey : null,
      icon: Icons.add,
      label: AppLocalizations.of(context)!.addAudioFile,
      onTap: () {
        if (folderProvider.isSongLimitReached(folderId)) {
          folderProvider.showSongLimitDialog(context);
        } else {
          _showSongDialog(context, songProvider, folderId: folderId);
        }
      },
    );
  }

  Widget _buildAddMultipleGridTile(
    BuildContext context,
    SongProvider songProvider,
    String folderId,
  ) {
    final folderProvider = Provider.of<FolderProvider>(context, listen: false);

    return _buildAddTile(
      context,
      icon: Icons.playlist_add,
      label: AppLocalizations.of(context)!.addMultipleAudioFiles,
      onTap: () {
        if (folderProvider.isSongLimitReached(folderId)) {
          folderProvider.showSongLimitDialog(context);
          return;
        }
        _pickMultipleAudioFiles(
          context,
          songProvider,
          folderProvider,
          folderId,
        );
      },
    );
  }

  Future<void> _pickMultipleAudioFiles(
    BuildContext context,
    SongProvider songProvider,
    FolderProvider folderProvider,
    String folderId,
  ) async {
    final settings = Provider.of<SettingsProvider>(context, listen: false);
    final files = await AudioIntentService().pickAudioFromApp(
      filterAudioOnly: settings.filterAudioOnly,
    );

    if (!context.mounted) return;

    int addedCount = 0;
    bool limitReached = false;
    for (final audioFile in files) {
      final path = audioFile.sourceUri.isScheme('file')
          ? audioFile.sourceUri.toFilePath()
          : audioFile.sourceUri.toString();

      final isValid = await _isValidAudioFile(path);
      if (!isValid) continue;

      final title = (audioFile.displayName ?? path.split('/').last).replaceAll(
        RegExp(r'\.[^.]+$'),
        '',
      );

      List<(String, String)> entries = [(path, title)];
      if (!limitReached && context.mounted) {
        final chapters = await _maybeSplitByChapters(context, path, title);
        if (chapters != null) entries = _chapterEntries(chapters, title);
      }

      final added = _addSongsToFolder(
        songProvider,
        folderProvider,
        folderId,
        entries,
      );
      addedCount += added.length;
      if (added.length < entries.length) limitReached = true;
    }

    if (!context.mounted) return;
    if (addedCount > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.filesAdded(addedCount)),
        ),
      );
    }
    if (limitReached) {
      folderProvider.showSongLimitDialog(context);
    }
  }

  List<(String, String)> _chapterEntries(
    List<ExternalAudioFile> chapters,
    String bookTitle,
  ) => [
    for (final (i, chapter) in chapters.indexed)
      (
        chapter.sourceUri.toFilePath(),
        (chapter.displayName?.isNotEmpty ?? false)
            ? chapter.displayName!
            : '$bookTitle ${i + 1}',
      ),
  ];

  /// Adds (path, title) entries as songs to the folder. Files that exceed
  /// the song limit are deleted. Returns the added songs.
  List<Song> _addSongsToFolder(
    SongProvider songProvider,
    FolderProvider folderProvider,
    String folderId,
    List<(String, String)> entries, {
    bool isLoopEnabled = false,
    bool rememberPosition = false,
  }) {
    final added = <Song>[];
    for (final (songPath, songTitle) in entries) {
      if (folderProvider.isSongLimitReached(folderId)) {
        _deleteQuietly(songPath);
        continue;
      }
      final newSong = Song(
        id: const Uuid().v4(),
        title: songTitle,
        filePath: songPath,
        isLoopEnabled: isLoopEnabled,
        rememberPosition: rememberPosition,
      );
      songProvider.addSong(newSong);
      folderProvider.addSongToFolder(folderId, newSong.id);
      added.add(newSong);
      debugPrint('📥 Import: Added "$songTitle" to folder $folderId');
    }
    return added;
  }

  static const _chapterExtensions = ['.m4b', '.m4a'];

  /// Offers to split an audiobook with chapters into one file per chapter.
  /// Returns the chapter files, or null if the file is added as it is.
  Future<List<ExternalAudioFile>?> _maybeSplitByChapters(
    BuildContext context,
    String path,
    String title,
  ) async {
    if (!_chapterExtensions.contains(p.extension(path).toLowerCase())) {
      return null;
    }
    final count = await AudioIntentService().countChapters(path);
    if (count < 2 || !context.mounted) return null;

    final l10n = AppLocalizations.of(context)!;
    final split = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.audiobookChaptersTitle),
        content: Text(l10n.audiobookChaptersMessage(title, count)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.keepAsOneFile),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.splitIntoChapters),
          ),
        ],
      ),
    );
    if (split != true || !context.mounted) return null;

    final navigator = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(context);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 24),
              Expanded(child: Text(l10n.splittingChapters)),
            ],
          ),
        ),
      ),
    );
    final chapters = await AudioIntentService().splitByChapters(path);
    navigator.pop();

    if (chapters == null) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.splitChaptersFailed)),
      );
    }
    return chapters;
  }

  void _deleteQuietly(String path) {
    if (path.startsWith('content://')) return;
    File(path).delete().catchError((_) => File(path));
  }

  void _showAddFolderDialog(
    BuildContext context,
    FolderProvider folderProvider,
  ) {
    final TextEditingController nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.addNewFolder),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context)!.folderName,
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          TextButton(
            onPressed: () {
              if (nameController.text.isNotEmpty) {
                final folder = Folder(
                  id: const Uuid().v4(),
                  name: nameController.text,
                  songIds: [],
                  isExpanded: true,
                );
                folderProvider.addFolder(folder);
                Navigator.pop(context);
                _initializeTutorial();
              }
            },
            child: Text(AppLocalizations.of(context)!.create),
          ),
        ],
      ),
    );
  }

  void _showSongDialog(
    BuildContext context,
    SongProvider songProvider, {
    Song? song,
    String? folderId,
  }) {
    final bool isEditing = song != null;
    final TextEditingController titleController = TextEditingController(
      text: song?.title ?? '',
    );
    final TextEditingController filePathController = TextEditingController(
      text: song?.filePath ?? '',
    );
    final String? originalFilePath = song?.filePath;
    String? dialogNfcUuid = song?.connectedNfcUuid;
    bool isConnecting = false; // Prevent double-click issues

    final nfcService = Provider.of<NFCService>(context, listen: false);
    final mappingProvider = Provider.of<NFCMusicMappingProvider>(
      context,
      listen: false,
    );
    final folderProvider = Provider.of<FolderProvider>(context, listen: false);

    // Identify the current folder
    String? currentFolderId = folderId;
    if (currentFolderId == null && song != null) {
      try {
        currentFolderId = folderProvider.folders
            .firstWhere((f) => f.songIds.contains(song.id))
            .id;
      } catch (_) {}
    }
    if (currentFolderId == null) {
      // Fallback to expanded folder or first folder
      try {
        currentFolderId = folderProvider.folders
            .firstWhere((f) => f.isExpanded)
            .id;
      } catch (_) {
        if (folderProvider.folders.isNotEmpty) {
          currentFolderId = folderProvider.folders.first.id;
        }
      }
    }

    // Create a stateful wrapper to track dialog state
    final dialogState = _DialogState();
    bool tutorialTriggered = false;

    // Playback options
    bool isLoopEnabled = song?.isLoopEnabled ?? false;
    bool rememberPosition = song?.rememberPosition ?? false;

    // Enable edit mode to pause player triggering during editing
    nfcService.setEditMode(true);

    // The handler is (re)defined in the dialog builder so it always uses the
    // current setState/dialogContext. Only this stable forwarder is
    // registered, exactly once: registering the handler itself on every
    // rebuild leaked listeners that kept calling setEditMode(false) after the
    // dialog closed, which re-enabled NFC playback during edit/quick-connect.
    void Function()? updateNfcUuid;
    void nfcListener() => updateNfcUuid?.call();
    nfcService.addListener(nfcListener);

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) {
          // Show tutorial if needed (Step 1: Attach File)
          if (!tutorialTriggered &&
              TutorialService.instance.shouldShowSongDialogTutorial) {
            tutorialTriggered = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              final targets = createTutorialTargets(
                context: dialogContext,
                attachFileButtonKey: _attachFileButtonKey,
              );

              if (targets.isNotEmpty) {
                showTutorial(
                  context: dialogContext,
                  targets: targets,
                  onFinish: () {
                    TutorialService.instance.markSongDialogTutorialShown();
                  },
                  onSkip: () {
                    TutorialService.instance.markSongDialogTutorialShown();
                  },
                );
              }
            });
          }

          // Define the listener function
          updateNfcUuid = () {
            if (!dialogState.isOpen) {
              nfcService.removeListener(nfcListener);
              nfcService.setEditMode(false);
              return;
            }

            // Skip if already in the middle of connecting (prevents duplicate triggers)
            if (isConnecting) {
              return;
            }

            final currentNfcUuid = nfcService.currentNfcUuid;
            if (currentNfcUuid != null && currentNfcUuid != dialogNfcUuid) {
              // Check if this NFC is already linked in the same folder
              Song? existingSong;
              try {
                if (currentFolderId != null) {
                  final currentFolder = folderProvider.folders.firstWhere(
                    (f) => f.id == currentFolderId,
                  );
                  existingSong = songProvider.songs.firstWhere(
                    (s) =>
                        s.connectedNfcUuid == currentNfcUuid &&
                        currentFolder.songIds.contains(s.id) &&
                        (song == null || s.id != song.id),
                  );
                }
              } catch (_) {
                existingSong = null;
              }

              if (existingSong == null) {
                // Automatically link if not already linked to another song in this folder
                setState(() {
                  dialogNfcUuid = currentNfcUuid;
                });
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(
                    content: Text(
                      AppLocalizations.of(
                        dialogContext,
                      )!.nfcLinkedAutomatically,
                    ),
                    duration: const Duration(seconds: 1),
                  ),
                );
              } else {
                // Just trigger rebuild to show the "Use This NFC" button for manual resolution
                // But don't trigger if we're already processing a connection
                setState(() {});
              }
            }
          };

          return AlertDialog(
            title: Text(
              isEditing
                  ? AppLocalizations.of(dialogContext)!.editSong
                  : AppLocalizations.of(dialogContext)!.addNewSong,
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: filePathController,
                          decoration: InputDecoration(
                            labelText: AppLocalizations.of(
                              dialogContext,
                            )!.audioSource,
                          ),
                          readOnly: true,
                        ),
                      ),
                      IconButton(
                        key: _attachFileButtonKey,
                        icon: const Icon(Icons.attach_file),
                        onPressed: () async {
                          final settings = Provider.of<SettingsProvider>(
                            dialogContext,
                            listen: false,
                          );
                          final files = await AudioIntentService()
                              .pickAudioFromApp(
                                filterAudioOnly: settings.filterAudioOnly,
                              );
                          if (!dialogContext.mounted) return;
                          if (files.isEmpty) return;
                          final audioFile = files.first;
                          final path = audioFile.sourceUri.isScheme('file')
                              ? audioFile.sourceUri.toFilePath()
                              : audioFile.sourceUri.toString();
                          final isValid = await _isValidAudioFile(path);
                          if (!dialogContext.mounted) return;
                          if (!isValid) {
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                              SnackBar(
                                content: Text(
                                  AppLocalizations.of(
                                    dialogContext,
                                  )!.rejectedInvalidAudio,
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }
                          final targetFolderId = currentFolderId;
                          if (!isEditing && targetFolderId != null) {
                            final bookTitle = titleController.text.isNotEmpty
                                ? titleController.text
                                : (audioFile.displayName ?? p.basename(path))
                                      .replaceAll(RegExp(r'\.[^.]+$'), '');
                            final chapters = await _maybeSplitByChapters(
                              dialogContext,
                              path,
                              bookTitle,
                            );
                            if (!dialogContext.mounted) return;
                            if (chapters != null) {
                              final entries = _chapterEntries(
                                chapters,
                                bookTitle,
                              );
                              final added = _addSongsToFolder(
                                songProvider,
                                folderProvider,
                                targetFolderId,
                                entries,
                                isLoopEnabled: isLoopEnabled,
                                rememberPosition: rememberPosition,
                              );
                              if (dialogNfcUuid != null && added.isNotEmpty) {
                                mappingProvider.addMapping(
                                  NFCMusicMapping(
                                    nfcUuid: dialogNfcUuid!,
                                    songId: added.first.id,
                                  ),
                                );
                                added.first.connectedNfcUuid = dialogNfcUuid;
                                songProvider.updateSong(added.first);
                              }
                              dialogState.isOpen = false;
                              nfcService.removeListener(nfcListener);
                              nfcService.setEditMode(false);
                              Navigator.pop(dialogContext);
                              if (!context.mounted) return;
                              if (added.isNotEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      AppLocalizations.of(
                                        context,
                                      )!.filesAdded(added.length),
                                    ),
                                  ),
                                );
                              }
                              if (added.length < entries.length) {
                                folderProvider.showSongLimitDialog(context);
                              }
                              return;
                            }
                          }
                          setState(() {
                            filePathController.text = path;
                            if (titleController.text.isEmpty &&
                                audioFile.displayName != null) {
                              titleController.text = audioFile.displayName!
                                  .replaceAll(RegExp(r'\.[^.]+$'), '');
                            }
                          });
                          ScaffoldMessenger.of(dialogContext).showSnackBar(
                            SnackBar(
                              content: Text(
                                AppLocalizations.of(
                                  dialogContext,
                                )!.audioSelected(
                                  audioFile.displayName ?? 'Unknown',
                                ),
                              ),
                            ),
                          );
                          // Show tutorial Step 2: NFC Connection
                          if (TutorialService
                              .instance
                              .shouldShowNfcConnectionTutorial) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              final targets = createTutorialTargets(
                                context: dialogContext,
                                nfcAreaKey: _nfcAreaKey,
                              );
                              if (targets.isNotEmpty) {
                                showTutorial(
                                  context: dialogContext,
                                  targets: targets,
                                  onFinish: () => TutorialService.instance
                                      .markNfcConnectionTutorialShown(),
                                  onSkip: () => TutorialService.instance
                                      .markNfcConnectionTutorialShown(),
                                );
                              }
                            });
                          }
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.mic),
                        tooltip: 'Record Audio',
                        onPressed: () {
                          _openVoiceRecorderApp(context);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleController,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(dialogContext)!.title,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppLocalizations.of(dialogContext)!.playbackOptions,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.repeat),
                      const SizedBox(width: 12),
                      Text(AppLocalizations.of(dialogContext)!.loopPlayback),
                      const Spacer(),
                      Switch(
                        value: isLoopEnabled,
                        onChanged: (value) {
                          setState(() {
                            isLoopEnabled = value;
                          });
                        },
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const Icon(Icons.restore),
                      const SizedBox(width: 12),
                      Text(
                        AppLocalizations.of(dialogContext)!.rememberPosition,
                      ),
                      const Spacer(),
                      Switch(
                        value: rememberPosition,
                        onChanged: (value) {
                          setState(() {
                            rememberPosition = value;
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (nfcService.isNfcAvailable) ...[
                    Text(AppLocalizations.of(dialogContext)!.nfcConfiguration),
                    const SizedBox(height: 8),
                    Container(
                      key: _nfcAreaKey,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: dialogNfcUuid != null
                              ? Colors.green
                              : Colors.grey,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (dialogNfcUuid != null) ...[
                            Text(
                              AppLocalizations.of(
                                dialogContext,
                              )!.assignedNfc(dialogNfcUuid!.substring(0, 8)),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],

                          if (nfcService.currentNfcUuid != null &&
                              nfcService.currentNfcUuid != dialogNfcUuid) ...[
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.blue[50],
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: Colors.blue[300]!),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppLocalizations.of(
                                      dialogContext,
                                    )!.newNfcDetected(
                                      nfcService.currentNfcUuid!.substring(
                                        0,
                                        8,
                                      ),
                                    ),
                                    style: const TextStyle(
                                      color: Colors.blue,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  ElevatedButton(
                                    onPressed: isConnecting
                                        ? null
                                        : () async {
                                            setState(() => isConnecting = true);
                                            final currentNfcUuid =
                                                nfcService.currentNfcUuid;
                                            if (currentNfcUuid == null) {
                                              setState(
                                                () => isConnecting = false,
                                              );
                                              return;
                                            }

                                            // Check if this NFC is already connected to another folder
                                            // (conflicts with folders are OK to show, songs within same folder handled later)
                                            Folder? conflictingFolder;
                                            try {
                                              conflictingFolder = folderProvider
                                                  .folders
                                                  .firstWhere(
                                                    (f) =>
                                                        f.connectedNfcUuid ==
                                                            currentNfcUuid &&
                                                        f.id != currentFolderId,
                                                  );
                                            } catch (_) {
                                              conflictingFolder = null;
                                            }

                                            // If conflict with folder, show dialog first
                                            if (conflictingFolder != null &&
                                                dialogContext.mounted) {
                                              final shouldReplace = await showDialog<bool>(
                                                context: dialogContext,
                                                builder: (ctx) => AlertDialog(
                                                  title: Text(
                                                    AppLocalizations.of(
                                                      dialogContext,
                                                    )!.nfcTagAlreadyConnected,
                                                  ),
                                                  content: Column(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        AppLocalizations.of(
                                                          dialogContext,
                                                        )!.nfcAlreadyConnectedToFolder,
                                                      ),
                                                      const SizedBox(height: 8),
                                                      Text(
                                                        '"${conflictingFolder!.name}"',
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 8),
                                                      Text(
                                                        AppLocalizations.of(
                                                          dialogContext,
                                                        )!.replaceConnectionQuestion,
                                                      ),
                                                    ],
                                                  ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.of(
                                                            ctx,
                                                          ).pop(false),
                                                      child: Text(
                                                        AppLocalizations.of(
                                                          dialogContext,
                                                        )!.keepExisting,
                                                      ),
                                                    ),
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.of(
                                                            ctx,
                                                          ).pop(true),
                                                      child: Text(
                                                        AppLocalizations.of(
                                                          dialogContext,
                                                        )!.replaceConnection,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              );

                                              if (shouldReplace == false) {
                                                setState(
                                                  () => isConnecting = false,
                                                );
                                                return;
                                              }

                                              // Disconnect the conflicting folder
                                              folderProvider
                                                  .disconnectFolderFromNfc(
                                                    conflictingFolder.id,
                                                  );
                                            }

                                            // Original conflict check for songs in same folder continues here...

                                            Song? existingSong;
                                            try {
                                              // Only check for existing connection within the same folder
                                              if (currentFolderId != null) {
                                                final currentFolder =
                                                    folderProvider.folders
                                                        .firstWhere(
                                                          (f) =>
                                                              f.id ==
                                                              currentFolderId,
                                                        );
                                                existingSong = songProvider
                                                    .songs
                                                    .firstWhere(
                                                      (s) =>
                                                          s.connectedNfcUuid ==
                                                              currentNfcUuid &&
                                                          currentFolder.songIds
                                                              .contains(s.id) &&
                                                          (song == null ||
                                                              s.id != song.id),
                                                    );
                                              }
                                            } catch (_) {
                                              existingSong = null;
                                            }

                                            bool shouldUseNewNfc = true;
                                            if (existingSong != null) {
                                              if (!dialogContext.mounted) {
                                                setState(
                                                  () => isConnecting = false,
                                                );
                                                return;
                                              }
                                              shouldUseNewNfc =
                                                  await showDialog<bool>(
                                                    context: dialogContext,
                                                    builder: (BuildContext context) {
                                                      return AlertDialog(
                                                        title: Text(
                                                          AppLocalizations.of(
                                                            dialogContext,
                                                          )!.nfcTagAlreadyConnected,
                                                        ),
                                                        content: Column(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Text(
                                                              AppLocalizations.of(
                                                                dialogContext,
                                                              )!.nfcAlreadyConnectedTo,
                                                            ),
                                                            const SizedBox(
                                                              height: 8,
                                                            ),
                                                            Text(
                                                              '"${existingSong!.title}"',
                                                              style: const TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                              height: 8,
                                                            ),
                                                            Text(
                                                              AppLocalizations.of(
                                                                dialogContext,
                                                              )!.replaceConnectionQuestion,
                                                            ),
                                                          ],
                                                        ),
                                                        actions: [
                                                          TextButton(
                                                            onPressed: () =>
                                                                Navigator.of(
                                                                  dialogContext,
                                                                ).pop(false),
                                                            child: Text(
                                                              AppLocalizations.of(
                                                                dialogContext,
                                                              )!.keepExisting,
                                                            ),
                                                          ),
                                                          TextButton(
                                                            onPressed: () =>
                                                                Navigator.of(
                                                                  dialogContext,
                                                                ).pop(true),
                                                            child: Text(
                                                              AppLocalizations.of(
                                                                dialogContext,
                                                              )!.replaceConnection,
                                                            ),
                                                          ),
                                                        ],
                                                      );
                                                    },
                                                  ) ??
                                                  false;

                                              // Roll back folder disconnect if user declined song conflict
                                              if (!shouldUseNewNfc &&
                                                  conflictingFolder != null) {
                                                folderProvider
                                                    .connectFolderToNfc(
                                                      conflictingFolder.id,
                                                      currentNfcUuid,
                                                    );
                                              }
                                            }

                                            if (shouldUseNewNfc) {
                                              // Only remove mapping from songs in the same folder
                                              if (currentFolderId != null) {
                                                final currentFolder =
                                                    folderProvider.folders
                                                        .firstWhere(
                                                          (f) =>
                                                              f.id ==
                                                              currentFolderId,
                                                        );
                                                final songsWithThisNfcInFolder =
                                                    songProvider.songs
                                                        .where(
                                                          (s) =>
                                                              s.connectedNfcUuid ==
                                                                  currentNfcUuid &&
                                                              currentFolder
                                                                  .songIds
                                                                  .contains(
                                                                    s.id,
                                                                  ) &&
                                                              (song == null ||
                                                                  s.id !=
                                                                      song.id),
                                                        )
                                                        .toList();
                                                for (final s
                                                    in songsWithThisNfcInFolder) {
                                                  songProvider.updateSong(
                                                    Song(
                                                      id: s.id,
                                                      title: s.title,
                                                      filePath: s.filePath,
                                                      connectedNfcUuid: null,
                                                      isLoopEnabled:
                                                          s.isLoopEnabled,
                                                      rememberPosition:
                                                          s.rememberPosition,
                                                      savedPositionMs:
                                                          s.savedPositionMs,
                                                    ),
                                                  );
                                                  mappingProvider.removeMapping(
                                                    s.id,
                                                  );
                                                }
                                              }
                                              setState(() {
                                                dialogNfcUuid = currentNfcUuid;
                                              });
                                            }
                                            if (dialogContext.mounted) {
                                              setState(
                                                () => isConnecting = false,
                                              );
                                            }
                                          },
                                    child: Text(
                                      AppLocalizations.of(
                                        dialogContext,
                                      )!.useThisNfc,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],

                          if (nfcService.currentNfcUuid == null ||
                              nfcService.currentNfcUuid == dialogNfcUuid)
                            dialogNfcUuid != null
                                ? Text(
                                    AppLocalizations.of(
                                      dialogContext,
                                    )!.nfcAssignedReady,
                                  )
                                : nfcService.isScanning
                                ? Text(
                                    AppLocalizations.of(
                                      dialogContext,
                                    )!.scanningForNfc,
                                    style: const TextStyle(color: Colors.blue),
                                  )
                                : Text(
                                    AppLocalizations.of(
                                      dialogContext,
                                    )!.waitingForNfc,
                                    style: const TextStyle(color: Colors.grey),
                                  ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  dialogState.isOpen = false;
                  nfcService.removeListener(nfcListener);
                  nfcService.setEditMode(false);
                  Navigator.pop(dialogContext);
                },
                child: Text(AppLocalizations.of(dialogContext)!.cancel),
              ),
              TextButton(
                onPressed: () async {
                  if (filePathController.text.isNotEmpty) {
                    if (!dialogContext.mounted) return;
                    final isValid = await _isValidAudioFile(
                      filePathController.text,
                    );
                    if (!isValid) {
                      if (!dialogContext.mounted) return;
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        SnackBar(
                          content: Text(
                            AppLocalizations.of(
                              dialogContext,
                            )!.cannotSaveInvalidAudio,
                          ),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    final String finalTitle = titleController.text.isNotEmpty
                        ? titleController.text
                        : _getDisplayName(filePathController.text);

                    final newSong = Song(
                      id: song?.id ?? const Uuid().v4(),
                      title: finalTitle,
                      filePath: filePathController.text,
                      connectedNfcUuid: dialogNfcUuid,
                      isLoopEnabled: isLoopEnabled,
                      rememberPosition: rememberPosition,
                    );

                    if (isEditing) {
                      // Delete old audio file if it was replaced with a different one
                      if (originalFilePath != null &&
                          originalFilePath != filePathController.text &&
                          !originalFilePath.startsWith('content://')) {
                        final otherSongsUseFile = songProvider.songs.any(
                          (s) =>
                              s.id != song.id && s.filePath == originalFilePath,
                        );
                        if (!otherSongsUseFile) {
                          try {
                            final oldFile = File(originalFilePath);
                            if (await oldFile.exists()) {
                              await oldFile.delete();
                              debugPrint(
                                '🗑️ Deleted old audio file: $originalFilePath',
                              );
                            }
                          } catch (e) {
                            debugPrint(
                              '⚠️ Failed to delete old audio file: $e',
                            );
                          }
                        }
                      }
                      songProvider.updateSong(newSong);
                    } else {
                      songProvider.addSong(newSong);

                      // Add to folder if provided
                      if (folderId != null) {
                        folderProvider.addSongToFolder(folderId, newSong.id);
                      }
                    }

                    if (dialogNfcUuid != song?.connectedNfcUuid) {
                      if (song != null) {
                        mappingProvider.removeMapping(song.id);
                      }
                      if (dialogNfcUuid != null) {
                        mappingProvider.addMapping(
                          NFCMusicMapping(
                            nfcUuid: dialogNfcUuid!,
                            songId: newSong.id,
                          ),
                        );
                      }
                    }

                    dialogState.isOpen = false;
                    nfcService.removeListener(nfcListener);
                    nfcService.setEditMode(false);
                    if (!dialogContext.mounted) return;
                    Navigator.pop(dialogContext);

                    // Show settings tutorial if a new song was added and it's the first time
                    if (!isEditing &&
                        TutorialService.instance.shouldShowSettingsTutorial) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!mounted) return;
                        final targets = createTutorialTargets(
                          context: context,
                          settingsMenuKey: _settingsMenuKey,
                        );
                        if (targets.isNotEmpty) {
                          showTutorial(
                            context: context,
                            targets: targets,
                            onFinish: () => TutorialService.instance
                                .markSettingsTutorialShown(),
                            onSkip: () => TutorialService.instance
                                .markSettingsTutorialShown(),
                          );
                        }
                      });
                    }
                  }
                },
                child: Text(
                  isEditing
                      ? AppLocalizations.of(dialogContext)!.save
                      : AppLocalizations.of(dialogContext)!.create,
                ),
              ),
            ],
          );
        },
      ),
    ).then((_) {
      // Runs on every dismissal path (Cancel, Save, tap outside, back button).
      // Without this, closing the dialog via barrier/back left edit mode stuck
      // on, which silently blocked all NFC-triggered playback afterwards.
      dialogState.isOpen = false;
      nfcService.removeListener(nfcListener);
      nfcService.clearCurrentNfcUuid();
      nfcService.setEditMode(false);
    });

    if (nfcService.isNfcAvailable && !nfcService.isScanning) {
      nfcService.startNfcSession();
    }
  }

  List<Song> _songsOfFolder(Folder folder, SongProvider songProvider) {
    final byId = {for (final s in songProvider.songs) s.id: s};
    return folder.songIds.map((id) => byId[id]).nonNulls.toList();
  }

  void _toggleQuickConnectSelection({String? songId, String? folderId}) {
    setState(() {
      if (songId != null) {
        _quickConnectSelectedSongId = _quickConnectSelectedSongId == songId
            ? null
            : songId;
        _quickConnectSelectedFolderId = null;
      } else if (folderId != null) {
        _quickConnectSelectedFolderId =
            _quickConnectSelectedFolderId == folderId ? null : folderId;
        _quickConnectSelectedSongId = null;
      }
    });
  }

  void _playOrToggleFolder({
    required Folder folder,
    required List<Folder> children,
    required List<Song> folderSongs,
    required bool isActive,
    required SongProvider songProvider,
    required MusicPlayer musicPlayer,
  }) {
    if (isActive) {
      if (musicPlayer.isPlaying) {
        musicPlayer.pauseMusic();
      } else {
        musicPlayer.resumeMusic();
      }
      return;
    }

    Folder target = folder;
    List<Song> songs = folderSongs;
    if (children.isNotEmpty) {
      // Group folder: play a random subfolder's playlist
      final withSongs = children.where((c) => c.songIds.isNotEmpty).toList();
      if (withSongs.isEmpty) return;
      target = withSongs[Random().nextInt(withSongs.length)];
      songs = _songsOfFolder(target, songProvider);
    }
    if (songs.isEmpty) return;

    musicPlayer.startPlaylist(
      songs: songs,
      folderId: target.id,
      shuffle: target.isShuffleEnabled,
      loopPlaylist: target.isLoopPlaylistEnabled,
      startIndex: target.lastPlayedSongIndex,
      startPositionMs: target.lastPlayedPositionMs ?? 0,
    );
  }

  Widget _buildFolderWidget(
    BuildContext context,
    Folder folder,
    FolderProvider folderProvider,
    SongProvider songProvider,
    MusicPlayer musicPlayer, {
    int? reorderIndex,
    bool isSubfolder = false,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;

    final List<Folder> children = isSubfolder
        ? const []
        : folderProvider.getChildFolders(folder.id);
    final bool isGroupFolder = children.isNotEmpty;
    final List<Song> folderSongs = isGroupFolder
        ? const []
        : _songsOfFolder(folder, songProvider);

    final bool isFolderNfcConnected = folder.connectedNfcUuid != null;
    // For group folders: playlist is active if ANY child subfolder is playing
    final String? activeFolderId = musicPlayer.isPlaylistMode
        ? musicPlayer.currentPlaylistFolderId
        : null;
    final bool isActive =
        activeFolderId == folder.id ||
        (isGroupFolder && children.any((c) => c.id == activeFolderId));
    final bool canPlay = isGroupFolder
        ? children.any((c) => c.songIds.isNotEmpty)
        : folderSongs.isNotEmpty;

    final bool isQCSelected = _quickConnectSelectedFolderId == folder.id;
    final bool isQCFlash = _quickConnectFlashSuccessIds.contains(folder.id);

    final double radius = isSubfolder ? 12 : 16;
    final Color borderColor = isQCFlash
        ? Colors.green
        : isQCSelected || isActive
        ? scheme.primary
        : scheme.outlineVariant.withValues(alpha: 0.6);
    final double borderWidth = isQCFlash || isQCSelected || isActive ? 2 : 1;

    final String subtitle = isGroupFolder
        ? l10n.subfolderCount(children.length)
        : l10n.audioFileCount(folderSongs.length);

    Widget trailingAction;
    if (_quickConnectMode) {
      trailingAction = Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(
          isQCSelected ? Icons.radio_button_checked : Icons.radio_button_off,
          color: isQCSelected ? scheme.primary : scheme.onSurfaceVariant,
        ),
      );
    } else {
      final bool showPause = isActive && musicPlayer.isPlaying;
      final onPressed = canPlay
          ? () => _playOrToggleFolder(
              folder: folder,
              children: children,
              folderSongs: folderSongs,
              isActive: isActive,
              songProvider: songProvider,
              musicPlayer: musicPlayer,
            )
          : null;
      final icon = Icon(showPause ? Icons.pause : Icons.play_arrow);
      final tooltip = showPause ? l10n.pause : l10n.play;
      trailingAction = isActive
          ? IconButton.filled(
              onPressed: onPressed,
              icon: icon,
              tooltip: tooltip,
            )
          : IconButton.filledTonal(
              onPressed: onPressed,
              icon: icon,
              tooltip: tooltip,
            );
    }

    final header = InkWell(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(radius),
        bottom: folder.isExpanded ? Radius.zero : Radius.circular(radius),
      ),
      onTap: _quickConnectMode
          ? () {
              if (!folder.isExpanded) {
                folderProvider.toggleFolderExpansion(folder.id);
              }
              _toggleQuickConnectSelection(folderId: folder.id);
            }
          : () => folderProvider.toggleFolderExpansion(folder.id),
      onLongPress: () => _showFolderActionsDialog(
        context,
        folder,
        folderProvider,
        musicPlayer,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          isSubfolder ? 10 : 12,
          isSubfolder ? 8 : 12,
          4,
          isSubfolder ? 8 : 12,
        ),
        child: Row(
          children: [
            Container(
              width: isSubfolder ? 36 : 44,
              height: isSubfolder ? 36 : 44,
              decoration: BoxDecoration(
                color: isActive ? scheme.primary : scheme.primaryContainer,
                borderRadius: BorderRadius.circular(isSubfolder ? 10 : 12),
              ),
              child: Icon(
                isGroupFolder
                    ? Icons.topic_outlined
                    : (folder.isExpanded
                          ? Icons.folder_open_outlined
                          : Icons.folder_outlined),
                size: isSubfolder ? 20 : 24,
                color: isActive ? scheme.onPrimary : scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    folder.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style:
                        (isSubfolder
                                ? theme.textTheme.titleSmall
                                : theme.textTheme.titleMedium)
                            ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (isFolderNfcConnected) ...[
                        const SizedBox(width: 8),
                        Icon(Icons.nfc, size: 14, color: scheme.primary),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            trailingAction,
            IconButton(
              icon: const Icon(Icons.more_vert),
              tooltip: l10n.moreActions,
              onPressed: () => _showFolderActionsDialog(
                context,
                folder,
                folderProvider,
                musicPlayer,
              ),
            ),
            if (reorderIndex != null)
              ReorderableDragStartListener(
                index: reorderIndex,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 12,
                  ),
                  child: Icon(
                    Icons.drag_indicator,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    Widget content;
    if (!folder.isExpanded) {
      content = const SizedBox(width: double.infinity);
    } else if (isGroupFolder) {
      content = _buildGroupFolderContent(
        context,
        folder,
        children,
        folderProvider,
        songProvider,
        musicPlayer,
      );
    } else {
      content = Padding(
        padding: EdgeInsets.fromLTRB(
          isSubfolder ? 10 : 12,
          0,
          isSubfolder ? 10 : 12,
          isSubfolder ? 10 : 12,
        ),
        child: _buildSongGrid(
          context,
          folder,
          folderSongs,
          folderProvider,
          songProvider,
          musicPlayer,
        ),
      );
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: isQCFlash
            ? Colors.green.withValues(alpha: 0.15)
            : isSubfolder
            ? scheme.surface
            : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: content,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSongGrid(
    BuildContext context,
    Folder folder,
    List<Song> folderSongs,
    FolderProvider folderProvider,
    SongProvider songProvider,
    MusicPlayer musicPlayer,
  ) {
    return GridView.extent(
      maxCrossAxisExtent: 250,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      childAspectRatio: 2.8,
      padding: EdgeInsets.zero,
      children: [
        ...folderSongs.map(
          (song) => _buildSongTile(
            context,
            song,
            folder.id,
            folderProvider,
            songProvider,
            musicPlayer,
          ),
        ),
        if (!_quickConnectMode) ...[
          _buildAddSongGridTile(context, songProvider, folder.id),
          _buildAddMultipleGridTile(context, songProvider, folder.id),
        ],
      ],
    );
  }

  Widget _buildSongTile(
    BuildContext context,
    Song song,
    String folderId,
    FolderProvider folderProvider,
    SongProvider songProvider,
    MusicPlayer musicPlayer,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final bool isPlaying = musicPlayer.isSongPlaying(song.filePath);
    final bool isPaused = musicPlayer.isSongPaused(song.filePath);
    final bool isCurrent = isPlaying || isPaused;
    final bool hasNfc = song.connectedNfcUuid != null;
    final bool isQCSelected = _quickConnectSelectedSongId == song.id;
    final bool isQCFlash = _quickConnectFlashSuccessIds.contains(song.id);

    final Color background = isQCFlash
        ? Colors.green.withValues(alpha: 0.25)
        : isQCSelected
        ? scheme.primary.withValues(alpha: 0.15)
        : isCurrent
        ? scheme.primaryContainer
        : scheme.surfaceContainerHighest;
    final BorderSide side = isQCFlash
        ? const BorderSide(color: Colors.green, width: 2)
        : isQCSelected
        ? BorderSide(color: scheme.primary, width: 2)
        : BorderSide.none;

    final IconData leadingIcon = _quickConnectMode
        ? (isQCSelected ? Icons.check : Icons.nfc_outlined)
        : isPlaying
        ? Icons.pause
        : Icons.play_arrow;
    final bool leadingFilled = isCurrent || isQCSelected;

    return Semantics(
      button: true,
      label: song.title,
      hint: _quickConnectMode ? null : (isPlaying ? l10n.pause : l10n.play),
      child: Material(
        color: background,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: side,
        ),
        child: InkWell(
          onTap: _quickConnectMode
              ? () => _toggleQuickConnectSelection(songId: song.id)
              : () async {
                  if (isCurrent) {
                    await musicPlayer.togglePlayPause();
                  } else {
                    await musicPlayer.playSingleSong(song);
                  }
                },
          onLongPress: _quickConnectMode
              ? null
              : () => _showSongActionsDialog(
                  context,
                  song,
                  folderId,
                  folderProvider,
                  songProvider,
                ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: leadingFilled ? scheme.primary : scheme.surface,
                  ),
                  child: Icon(
                    leadingIcon,
                    size: 20,
                    color: leadingFilled ? scheme.onPrimary : scheme.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    song.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.2,
                      fontWeight: isCurrent ? FontWeight.w600 : null,
                      color: isCurrent
                          ? scheme.onPrimaryContainer
                          : scheme.onSurface,
                    ),
                  ),
                ),
                if (hasNfc) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.nfc, size: 16, color: scheme.primary),
                ],
                if (!_quickConnectMode)
                  IconButton(
                    icon: const Icon(Icons.more_vert, size: 20),
                    tooltip: l10n.moreActions,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 40,
                    ),
                    onPressed: () => _showSongActionsDialog(
                      context,
                      song,
                      folderId,
                      folderProvider,
                      songProvider,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDraggableFolderWidget(
    BuildContext context,
    Folder folder,
    FolderProvider folderProvider,
    SongProvider songProvider,
    MusicPlayer musicPlayer,
    int index,
  ) {
    return Padding(
      key: Key('folder_${folder.id}'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: _buildFolderWidget(
        context,
        folder,
        folderProvider,
        songProvider,
        musicPlayer,
        reorderIndex: index,
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Group folder helpers
  // ──────────────────────────────────────────────────────────────────────────

  Widget _buildGroupFolderContent(
    BuildContext context,
    Folder parentFolder,
    List<Folder> children,
    FolderProvider folderProvider,
    SongProvider songProvider,
    MusicPlayer musicPlayer,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (children.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                AppLocalizations.of(context)!.noSubfoldersYet,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                  fontSize: 13,
                ),
              ),
            ),
          ...children.map(
            (child) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _buildFolderWidget(
                context,
                child,
                folderProvider,
                songProvider,
                musicPlayer,
                isSubfolder: true,
              ),
            ),
          ),
          if (!_quickConnectMode)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.create_new_folder_outlined, size: 18),
                label: Text(AppLocalizations.of(context)!.addSubfolder),
                onPressed: () => _showAddSubFolderDialog(
                  context,
                  parentFolder,
                  folderProvider,
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showAddSubFolderDialog(
    BuildContext context,
    Folder parentFolder,
    FolderProvider folderProvider,
  ) {
    final nameController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(dialogContext)!.addSubfolder),
        content: TextField(
          controller: nameController,
          decoration: InputDecoration(
            labelText: AppLocalizations.of(dialogContext)!.folderName,
          ),
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(AppLocalizations.of(dialogContext)!.cancel),
          ),
          TextButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isNotEmpty) {
                folderProvider.addSubFolder(
                  parentFolder.id,
                  Folder(id: const Uuid().v4(), name: name),
                );
                Navigator.pop(dialogContext);
              }
            },
            child: Text(AppLocalizations.of(dialogContext)!.create),
          ),
        ],
      ),
    );
  }

  /// Converts an existing leaf folder (with songs) into a group by wrapping its
  /// songs inside a new subfolder. The user chooses the subfolder name.
  void _showConvertToGroupDialog(
    BuildContext context,
    Folder folder,
    FolderProvider folderProvider,
  ) {
    // Pre-fill with the folder's own name as a sensible default
    final nameController = TextEditingController(text: folder.name);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(dialogContext)!.convertToGroup),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppLocalizations.of(dialogContext)!.convertToGroupDescription),
            const SizedBox(height: 16),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(dialogContext)!.subfolderName,
              ),
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(AppLocalizations.of(dialogContext)!.cancel),
          ),
          TextButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isEmpty) return;

              // 1. Create the new subfolder with the same song list
              final newSubfolder = Folder(
                id: const Uuid().v4(),
                name: name,
                songIds: List<String>.from(folder.songIds),
                isShuffleEnabled: folder.isShuffleEnabled,
                isLoopPlaylistEnabled: folder.isLoopPlaylistEnabled,
                nfcSkipsToNext: folder.nfcSkipsToNext,
                nfcTagMode: folder.tagMode,
                connectedNfcUuid: folder.connectedNfcUuid,
                parentFolderId: folder.id,
              );
              folderProvider.addSubFolder(folder.id, newSubfolder);

              // 2. Remove all songs from the parent folder and clear its NFC
              //    (songs now live in the subfolder)
              final clearedFolder = folder.copyWith(
                songIds: [],
                connectedNfcUuid: () => null,
              );
              folderProvider.updateFolder(clearedFolder);

              Navigator.pop(dialogContext);
            },
            child: Text(AppLocalizations.of(dialogContext)!.convert),
          ),
        ],
      ),
    );
  }

  IconData _nfcTagModeIcon(NfcTagMode mode) => switch (mode) {
    NfcTagMode.togglePlayPause => Icons.play_circle_outline,
    NfcTagMode.nextTrack => Icons.skip_next,
    NfcTagMode.playWhilePresent => Icons.nfc,
  };

  String _nfcTagModeLabel(AppLocalizations l10n, NfcTagMode mode) =>
      switch (mode) {
        NfcTagMode.togglePlayPause => l10n.nfcTagModeToggle,
        NfcTagMode.nextTrack => l10n.nfcTagModeNextTrack,
        NfcTagMode.playWhilePresent => l10n.nfcTagModePlayWhilePresent,
      };

  String _nfcTagModeDescription(AppLocalizations l10n, NfcTagMode mode) =>
      switch (mode) {
        NfcTagMode.togglePlayPause => l10n.nfcTagModeToggleDescription,
        NfcTagMode.nextTrack => l10n.nfcTagModeNextTrackDescription,
        NfcTagMode.playWhilePresent =>
          l10n.nfcTagModePlayWhilePresentDescription,
      };

  Future<NfcTagMode?> _showNfcTagModeDialog(
    BuildContext context,
    NfcTagMode current,
  ) {
    final l10n = AppLocalizations.of(context)!;
    return showDialog<NfcTagMode>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(l10n.nfcTagMode),
        children: [
          for (final mode in NfcTagMode.values)
            ListTile(
              leading: Icon(_nfcTagModeIcon(mode)),
              title: Text(_nfcTagModeLabel(l10n, mode)),
              subtitle: Text(_nfcTagModeDescription(l10n, mode)),
              trailing: mode == current ? const Icon(Icons.check) : null,
              selected: mode == current,
              onTap: () => Navigator.pop(dialogContext, mode),
            ),
        ],
      ),
    );
  }

  void _showFolderActionsDialog(
    BuildContext context,
    Folder folder,
    FolderProvider folderProvider,
    MusicPlayer musicPlayer,
  ) {
    final nfcService = Provider.of<NFCService>(context, listen: false);
    // A folder is a group if it already has children OR if it is a root folder
    // with no songs yet (candidate to become a group).
    final bool isGroup = folderProvider.isGroupFolder(folder.id);
    // Root folders with no songs can still get a subfolder added.
    final bool canAddSubfolder =
        folder.parentFolderId == null && folder.songIds.isEmpty;

    showModalBottomSheet(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).padding.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  folder.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.edit),
                  title: Text(AppLocalizations.of(context)!.edit),
                  onTap: () async {
                    Navigator.pop(context);
                    await Future.delayed(const Duration(milliseconds: 100));
                    if (context.mounted) {
                      _showEditFolderDialog(context, folder, folderProvider);
                    }
                  },
                ),
                // "Add Subfolder" – visible for empty root folders or existing groups
                if (isGroup || canAddSubfolder)
                  ListTile(
                    leading: const Icon(Icons.create_new_folder_outlined),
                    title: Text(AppLocalizations.of(context)!.addSubfolder),
                    onTap: () async {
                      Navigator.pop(context);
                      await Future.delayed(const Duration(milliseconds: 100));
                      if (context.mounted) {
                        _showAddSubFolderDialog(
                          context,
                          folder,
                          folderProvider,
                        );
                      }
                    },
                  ),
                // "Convert to Group" – visible for root leaf folders that already
                // have songs (lets the user wrap existing songs in a subfolder)
                if (!isGroup &&
                    folder.parentFolderId == null &&
                    folder.songIds.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.folder_copy_outlined),
                    title: Text(AppLocalizations.of(context)!.convertToGroup),
                    onTap: () async {
                      Navigator.pop(context);
                      await Future.delayed(const Duration(milliseconds: 100));
                      if (context.mounted) {
                        _showConvertToGroupDialog(
                          context,
                          folder,
                          folderProvider,
                        );
                      }
                    },
                  ),
                if (nfcService.isNfcAvailable)
                  ListTile(
                    leading: Icon(
                      Icons.nfc,
                      color: folder.connectedNfcUuid != null
                          ? Colors.green
                          : null,
                    ),
                    title: Text(
                      folder.connectedNfcUuid != null
                          ? AppLocalizations.of(context)!.disconnectNfc
                          : AppLocalizations.of(context)!.connectNfc,
                    ),
                    subtitle: folder.connectedNfcUuid != null
                        ? Text(
                            AppLocalizations.of(context)!.assignedNfc(
                              folder.connectedNfcUuid!.substring(
                                0,
                                folder.connectedNfcUuid!.length.clamp(0, 8),
                              ),
                            ),
                          )
                        : null,
                    onTap: () async {
                      Navigator.pop(context);
                      await Future.delayed(const Duration(milliseconds: 100));
                      if (context.mounted) {
                        if (folder.connectedNfcUuid != null) {
                          folderProvider.disconnectFolderFromNfc(folder.id);
                        } else {
                          _showFolderNfcDialog(context, folder, folderProvider);
                        }
                      }
                    },
                  ),
                // Playback toggles: only for leaf folders (not group folders)
                if (!isGroup) ...[
                  ListTile(
                    leading: const Icon(Icons.shuffle),
                    title: Text(AppLocalizations.of(context)!.shufflePlayback),
                    trailing: Switch(
                      value: folder.isShuffleEnabled,
                      onChanged: (value) {
                        folderProvider.updateFolderShuffle(folder.id, value);
                        if (musicPlayer.isPlaylistMode &&
                            musicPlayer.currentPlaylistFolderId == folder.id) {
                          musicPlayer.setShuffleEnabled(value);
                        }
                        final updatedFolder = folderProvider.folders.firstWhere(
                          (f) => f.id == folder.id,
                        );
                        setModalState(() {
                          folder = updatedFolder;
                        });
                      },
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.repeat),
                    title: Text(AppLocalizations.of(context)!.loopPlaylist),
                    trailing: Switch(
                      value: folder.isLoopPlaylistEnabled,
                      onChanged: (value) {
                        folderProvider.updateFolderLoop(folder.id, value);
                        if (musicPlayer.isPlaylistMode &&
                            musicPlayer.currentPlaylistFolderId == folder.id) {
                          musicPlayer.setLoopPlaylistEnabled(value);
                        }
                        final updatedFolder = folderProvider.folders.firstWhere(
                          (f) => f.id == folder.id,
                        );
                        setModalState(() {
                          folder = updatedFolder;
                        });
                      },
                    ),
                  ),
                ],
                if (nfcService.isNfcAvailable)
                  ListTile(
                    leading: Icon(_nfcTagModeIcon(folder.tagMode)),
                    title: Text(AppLocalizations.of(context)!.nfcTagMode),
                    subtitle: Text(
                      _nfcTagModeLabel(
                        AppLocalizations.of(context)!,
                        folder.tagMode,
                      ),
                    ),
                    onTap: () async {
                      final mode = await _showNfcTagModeDialog(
                        context,
                        folder.tagMode,
                      );
                      if (mode == null || mode == folder.tagMode) return;
                      folderProvider.updateFolderNfcTagMode(folder.id, mode);
                      // A tag being watched may now belong to another mode.
                      nfcService.stopTagPresenceMonitoring();
                      if (!context.mounted) return;
                      final updatedFolder = folderProvider.folders.firstWhere(
                        (f) => f.id == folder.id,
                      );
                      setModalState(() {
                        folder = updatedFolder;
                      });
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.send_outlined),
                  title: Text(AppLocalizations.of(context)!.nearbySendToDevice),
                  onTap: () {
                    Navigator.pop(context);
                    _openShareSend(this.context, folderIds: {folder.id});
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete, color: Colors.red),
                  title: Text(
                    AppLocalizations.of(context)!.delete,
                    style: const TextStyle(color: Colors.red),
                  ),
                  onTap: () async {
                    Navigator.pop(context);
                    await Future.delayed(const Duration(milliseconds: 100));
                    if (context.mounted) {
                      _showDeleteFolderDialog(context, folder, folderProvider);
                    }
                  },
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(AppLocalizations.of(context)!.cancel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showFolderNfcDialog(
    BuildContext context,
    Folder folder,
    FolderProvider folderProvider,
  ) {
    final nfcService = Provider.of<NFCService>(context, listen: false);
    final songProvider = Provider.of<SongProvider>(context, listen: false);
    final mappingProvider = Provider.of<NFCMusicMappingProvider>(
      context,
      listen: false,
    );

    nfcService.setEditMode(true);

    showDialog(
      context: context,
      builder: (dialogContext) {
        String? detectedUuid;
        bool isConnecting = false; // Prevent double-click issues
        return StatefulBuilder(
          builder: (dialogContext, setState) {
            return ListenableBuilder(
              listenable: nfcService,
              builder: (context, _) {
                // NFCService clears currentNfcUuid shortly after a scan, so
                // keep the last detected tag until another one is scanned.
                detectedUuid = nfcService.currentNfcUuid ?? detectedUuid;
                final currentUuid = detectedUuid;

                return AlertDialog(
                  title: Text(
                    AppLocalizations.of(dialogContext)!.scanNfcForFolder,
                  ),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.of(
                          dialogContext,
                        )!.holdNfcTagNearDevice,
                      ),
                      const SizedBox(height: 16),
                      if (currentUuid != null) ...[
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: Colors.blue[300]!),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppLocalizations.of(
                                  dialogContext,
                                )!.newNfcDetected(
                                  currentUuid.substring(
                                    0,
                                    currentUuid.length.clamp(0, 8),
                                  ),
                                ),
                                style: const TextStyle(
                                  color: Colors.blue,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ElevatedButton(
                                onPressed: isConnecting
                                    ? null
                                    : () async {
                                        setState(() => isConnecting = true);
                                        // Check conflicts: song in same folder with this UUID
                                        Song? conflictingSong;
                                        try {
                                          conflictingSong = songProvider.songs
                                              .firstWhere(
                                                (s) =>
                                                    s.connectedNfcUuid ==
                                                        currentUuid &&
                                                    folder.songIds.contains(
                                                      s.id,
                                                    ),
                                              );
                                        } catch (_) {
                                          conflictingSong = null;
                                        }

                                        // Check conflicts: another folder with this UUID
                                        Folder? conflictingFolder;
                                        try {
                                          conflictingFolder = folderProvider
                                              .folders
                                              .firstWhere(
                                                (f) =>
                                                    f.connectedNfcUuid ==
                                                        currentUuid &&
                                                    f.id != folder.id,
                                              );
                                        } catch (_) {
                                          conflictingFolder = null;
                                        }

                                        bool shouldConnect = true;

                                        if (conflictingSong != null &&
                                            dialogContext.mounted) {
                                          shouldConnect =
                                              await showDialog<bool>(
                                                context: dialogContext,
                                                builder: (ctx) => AlertDialog(
                                                  title: Text(
                                                    AppLocalizations.of(
                                                      dialogContext,
                                                    )!.nfcTagAlreadyConnected,
                                                  ),
                                                  content: Column(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        AppLocalizations.of(
                                                          dialogContext,
                                                        )!.nfcAlreadyConnectedToSongInFolder,
                                                      ),
                                                      const SizedBox(height: 8),
                                                      Text(
                                                        '"${conflictingSong!.title}"',
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 8),
                                                      Text(
                                                        AppLocalizations.of(
                                                          dialogContext,
                                                        )!.replaceConnectionQuestion,
                                                      ),
                                                    ],
                                                  ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.of(
                                                            ctx,
                                                          ).pop(false),
                                                      child: Text(
                                                        AppLocalizations.of(
                                                          dialogContext,
                                                        )!.keepExisting,
                                                      ),
                                                    ),
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.of(
                                                            ctx,
                                                          ).pop(true),
                                                      child: Text(
                                                        AppLocalizations.of(
                                                          dialogContext,
                                                        )!.replaceConnection,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ) ??
                                              false;

                                          if (shouldConnect) {
                                            songProvider.disconnectSongFromNfc(
                                              conflictingSong.id,
                                            );
                                            mappingProvider.removeMapping(
                                              conflictingSong.id,
                                            );
                                          }
                                        }

                                        if (conflictingFolder != null &&
                                            shouldConnect &&
                                            dialogContext.mounted) {
                                          shouldConnect =
                                              await showDialog<bool>(
                                                context: dialogContext,
                                                builder: (ctx) => AlertDialog(
                                                  title: Text(
                                                    AppLocalizations.of(
                                                      dialogContext,
                                                    )!.nfcTagAlreadyConnected,
                                                  ),
                                                  content: Column(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        AppLocalizations.of(
                                                          dialogContext,
                                                        )!.nfcAlreadyConnectedToFolder,
                                                      ),
                                                      const SizedBox(height: 8),
                                                      Text(
                                                        '"${conflictingFolder!.name}"',
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 8),
                                                      Text(
                                                        AppLocalizations.of(
                                                          dialogContext,
                                                        )!.replaceConnectionQuestion,
                                                      ),
                                                    ],
                                                  ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.of(
                                                            ctx,
                                                          ).pop(false),
                                                      child: Text(
                                                        AppLocalizations.of(
                                                          dialogContext,
                                                        )!.keepExisting,
                                                      ),
                                                    ),
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.of(
                                                            ctx,
                                                          ).pop(true),
                                                      child: Text(
                                                        AppLocalizations.of(
                                                          dialogContext,
                                                        )!.replaceConnection,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ) ??
                                              false;

                                          if (shouldConnect) {
                                            folderProvider
                                                .disconnectFolderFromNfc(
                                                  conflictingFolder.id,
                                                );
                                          }
                                        }

                                        if (shouldConnect) {
                                          folderProvider.connectFolderToNfc(
                                            folder.id,
                                            currentUuid,
                                          );
                                          // Clear UUID to prevent duplicate conflict dialogs
                                          // from NFC service notifications during edit mode
                                          nfcService.clearCurrentNfcUuid();
                                          nfcService.setEditMode(false);
                                          if (dialogContext.mounted) {
                                            Navigator.of(dialogContext).pop();
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  AppLocalizations.of(
                                                    context,
                                                  )!.folderNfcConnected,
                                                ),
                                              ),
                                            );
                                          }
                                        }
                                        if (dialogContext.mounted) {
                                          setState(() => isConnecting = false);
                                        }
                                      },
                                child: Text(
                                  AppLocalizations.of(
                                    dialogContext,
                                  )!.useThisNfc,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        Text(
                          nfcService.isScanning
                              ? AppLocalizations.of(
                                  dialogContext,
                                )!.scanningForNfc
                              : AppLocalizations.of(
                                  dialogContext,
                                )!.waitingForNfc,
                          style: TextStyle(
                            color: nfcService.isScanning
                                ? Colors.blue
                                : Colors.grey,
                          ),
                        ),
                      ],
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () {
                        nfcService.clearCurrentNfcUuid();
                        nfcService.setEditMode(false);
                        Navigator.of(dialogContext).pop();
                      },
                      child: Text(AppLocalizations.of(dialogContext)!.cancel),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    ).then((_) {
      // Runs on every dismissal path (Cancel, connect, tap outside, back button)
      // so edit mode can never get stuck on and block NFC playback.
      nfcService.clearCurrentNfcUuid();
      nfcService.setEditMode(false);
    });
  }

  void _showEditFolderDialog(
    BuildContext context,
    Folder folder,
    FolderProvider folderProvider,
  ) {
    final TextEditingController nameController = TextEditingController(
      text: folder.name,
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.editFolder),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context)!.folderName,
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          TextButton(
            onPressed: () {
              if (nameController.text.isNotEmpty) {
                final updatedFolder = folder.copyWith(
                  name: nameController.text,
                );
                folderProvider.updateFolder(updatedFolder);
                Navigator.pop(context);
              }
            },
            child: Text(AppLocalizations.of(context)!.save),
          ),
        ],
      ),
    );
  }

  void _showDeleteFolderDialog(
    BuildContext context,
    Folder folder,
    FolderProvider folderProvider,
  ) {
    final songProvider = Provider.of<SongProvider>(context, listen: false);
    final mappingProvider = Provider.of<NFCMusicMappingProvider>(
      context,
      listen: false,
    );

    final bool isGroup = folderProvider.isGroupFolder(folder.id);
    final List<Folder> children = isGroup
        ? folderProvider.getChildFolders(folder.id)
        : [];
    // Collect all song IDs across all children (for group) or this folder (for leaf)
    final List<String> allSongIds = isGroup
        ? children.expand((c) => c.songIds).toList()
        : folder.songIds;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.deleteFolder),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppLocalizations.of(context)!.areYouSureDeleteFolder),
            const SizedBox(height: 8),
            Text(
              '${AppLocalizations.of(context)!.folderName}: ${folder.name}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (isGroup) ...[
              Text(
                AppLocalizations.of(
                  context,
                )!.deleteGroupWarning(children.length, allSongIds.length),
              ),
            ] else ...[
              Text(
                AppLocalizations.of(
                  context,
                )!.songsInFolder(folder.songIds.length),
              ),
            ],
            if (allSongIds.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                AppLocalizations.of(context)!.noteDeleteSongs,
                style: const TextStyle(fontSize: 12, color: Colors.red),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          TextButton(
            onPressed: () async {
              // Delete all songs (from children for group, or from folder for leaf)
              for (final songId in allSongIds) {
                try {
                  final song = songProvider.songs.firstWhere(
                    (s) => s.id == songId,
                  );
                  mappingProvider.removeMapping(song.id);
                  await SongFiles.deleteIfUnused(
                    song.filePath,
                    song.id,
                    songProvider.songs,
                  );
                  songProvider.removeSong(song.id);
                } catch (e) {
                  debugPrint(
                    '⚠️ Error deleting song $songId during folder deletion: $e',
                  );
                }
              }

              // Remove folder (and its children if group) from provider
              await folderProvider.removeFolder(folder.id);
              if (!context.mounted) return;
              Navigator.of(context).pop();
            },
            child: Text(
              AppLocalizations.of(context)!.deleteAll,
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  void _showSongActionsDialog(
    BuildContext context,
    Song song,
    String currentFolderId,
    FolderProvider folderProvider,
    SongProvider songProvider,
  ) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SingleChildScrollView(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppLocalizations.of(context)!.songActions,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.move_to_inbox),
                title: Text(AppLocalizations.of(context)!.moveToFolder),
                onTap: () async {
                  Navigator.pop(context);
                  await Future.delayed(const Duration(milliseconds: 100));
                  if (context.mounted) {
                    _showMoveCopySongDialog(
                      context,
                      song,
                      currentFolderId,
                      folderProvider,
                      songProvider,
                      isCopy: false,
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy),
                title: Text(AppLocalizations.of(context)!.copyToFolder),
                onTap: () async {
                  Navigator.pop(context);
                  await Future.delayed(const Duration(milliseconds: 100));
                  if (context.mounted) {
                    _showMoveCopySongDialog(
                      context,
                      song,
                      currentFolderId,
                      folderProvider,
                      songProvider,
                      isCopy: true,
                    );
                  }
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.edit),
                title: Text(AppLocalizations.of(context)!.editSong),
                onTap: () async {
                  Navigator.pop(context);
                  await Future.delayed(const Duration(milliseconds: 100));
                  if (context.mounted) {
                    _showSongDialog(context, songProvider, song: song);
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: Text(
                  AppLocalizations.of(context)!.deleteSong,
                  style: const TextStyle(color: Colors.red),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  await Future.delayed(const Duration(milliseconds: 100));
                  if (context.mounted) {
                    _showDeleteSongDialog(context, song, songProvider);
                  }
                },
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(AppLocalizations.of(context)!.cancel),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMoveCopySongDialog(
    BuildContext context,
    Song song,
    String currentFolderId,
    FolderProvider folderProvider,
    SongProvider songProvider, {
    required bool isCopy,
  }) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SingleChildScrollView(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isCopy
                    ? AppLocalizations.of(context)!.copySongToFolder
                    : AppLocalizations.of(context)!.moveSongToFolder,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ...folderProvider.folders
                  // Only show leaf folders (no children) as move/copy targets
                  .where((folder) => !folderProvider.isGroupFolder(folder.id))
                  .map((folder) {
                    if (folder.id == currentFolderId) {
                      return const SizedBox.shrink();
                    }
                    return ListTile(
                      leading: const Icon(Icons.folder),
                      title: Text(folder.name),
                      subtitle: folder.parentFolderId != null
                          ? Text(
                              folderProvider.folders
                                      .firstWhereOrNull(
                                        (f) => f.id == folder.parentFolderId,
                                      )
                                      ?.name ??
                                  '',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            )
                          : null,
                      onTap: () async {
                        final mappingProvider =
                            Provider.of<NFCMusicMappingProvider>(
                              context,
                              listen: false,
                            );
                        final result = isCopy
                            ? await folderProvider.copySongToFolder(
                                song.id,
                                folder.id,
                                songProvider,
                              )
                            : await folderProvider.moveSongToFolder(
                                song.id,
                                currentFolderId,
                                folder.id,
                                songProvider.songs,
                              );
                        if (result.success && isCopy) {
                          mappingProvider.syncWithSongs(songProvider.songs);
                        }

                        if (!context.mounted) return;

                        if (result.success) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isCopy
                                    ? AppLocalizations.of(
                                        context,
                                      )!.songCopiedToFolder(folder.name)
                                    : AppLocalizations.of(
                                        context,
                                      )!.songMovedToFolder(folder.name),
                              ),
                              backgroundColor: Colors.green,
                            ),
                          );
                        } else if (result.reason ==
                            MoveFailureReason.songLimit) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                AppLocalizations.of(context)!.songLimitReached,
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                        } else if (result.reason ==
                            MoveFailureReason.duplicate) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Song already exists in "${folder.name}"',
                              ),
                              backgroundColor: Colors.orange,
                            ),
                          );
                        } else if (result.reason ==
                            MoveFailureReason.nfcConflict) {
                          Navigator.pop(context);
                          _showNfcConflictDialog(
                            context,
                            song,
                            folder.id,
                            result.conflictingSongId!,
                            currentFolderId,
                            folderProvider,
                            songProvider,
                            isCopy: isCopy,
                          );
                        }
                      },
                    );
                  }),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(AppLocalizations.of(context)!.cancel),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showNfcConflictDialog(
    BuildContext context,
    Song song,
    String targetFolderId,
    String conflictingSongId,
    String currentFolderId,
    FolderProvider folderProvider,
    SongProvider songProvider, {
    bool isCopy = false,
  }) {
    final mappingProvider = Provider.of<NFCMusicMappingProvider>(
      context,
      listen: false,
    );
    final conflictingSong = songProvider.songs.firstWhereOrNull(
      (s) => s.id == conflictingSongId,
    );
    final targetFolder = folderProvider.folders.firstWhereOrNull(
      (f) => f.id == targetFolderId,
    );

    // Safety check - should never happen but prevents crashes
    if (conflictingSong == null || targetFolder == null) {
      Navigator.pop(context);
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.nfcConflictDetected),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppLocalizations.of(context)!.nfcConflictDescription),
            const SizedBox(height: 8),
            Text(
              AppLocalizations.of(
                context,
              )!.nfcTagId(song.connectedNfcUuid!.substring(0, 8)),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(AppLocalizations.of(context)!.existingSongInFolder),
            const SizedBox(height: 4),
            Text(
              '"${conflictingSong.title}"',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(AppLocalizations.of(context)!.whatWouldYouLikeToDo),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          TextButton(
            onPressed: () async {
              // Move/Copy without NFC - the moved song loses its NFC tag,
              // a copy is created without it (the original keeps its tag)
              final MoveResult result;
              if (isCopy) {
                result = await folderProvider.copySongToFolder(
                  song.id,
                  targetFolderId,
                  songProvider,
                  withNfc: false,
                  checkNfcConflict: false,
                );
              } else {
                songProvider.disconnectSongFromNfc(song.id);
                mappingProvider.removeMapping(song.id);
                result = await folderProvider.moveSongToFolder(
                  song.id,
                  currentFolderId,
                  targetFolderId,
                  songProvider.songs,
                );
              }

              if (!context.mounted) return;

              if (result.success) {
                // Close dialogs safely
                final navigator = Navigator.of(context);
                navigator.pop(); // Close conflict dialog
                if (context.mounted) {
                  navigator.pop(); // Close folder selection dialog
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isCopy
                            ? AppLocalizations.of(
                                context,
                              )!.songCopiedToFolder(targetFolder.name)
                            : AppLocalizations.of(
                                context,
                              )!.songMovedToFolder(targetFolder.name),
                      ),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              }
            },
            child: Text(AppLocalizations.of(context)!.moveWithoutNfc),
          ),
          ElevatedButton(
            onPressed: () async {
              // Replace NFC - remove NFC from existing song and keep on moved/copied song
              songProvider.disconnectSongFromNfc(conflictingSongId);
              mappingProvider.removeMapping(conflictingSongId);

              final result = isCopy
                  ? await folderProvider.copySongToFolder(
                      song.id,
                      targetFolderId,
                      songProvider,
                    )
                  : await folderProvider.moveSongToFolder(
                      song.id,
                      currentFolderId,
                      targetFolderId,
                      songProvider.songs,
                    );
              if (result.success && isCopy) {
                mappingProvider.syncWithSongs(songProvider.songs);
              }

              if (!context.mounted) return;

              if (result.success) {
                // Close dialogs safely
                final navigator = Navigator.of(context);
                navigator.pop(); // Close conflict dialog
                if (context.mounted) {
                  navigator.pop(); // Close folder selection dialog
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isCopy
                            ? AppLocalizations.of(
                                context,
                              )!.songCopiedToFolder(targetFolder.name)
                            : AppLocalizations.of(
                                context,
                              )!.songMovedToFolder(targetFolder.name),
                      ),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              }
            },
            child: Text(AppLocalizations.of(context)!.replaceNfcConnection),
          ),
        ],
      ),
    );
  }

  void _showDeleteSongDialog(
    BuildContext context,
    Song song,
    SongProvider songProvider,
  ) {
    final mappingProvider = Provider.of<NFCMusicMappingProvider>(
      context,
      listen: false,
    );
    final folderProvider = Provider.of<FolderProvider>(context, listen: false);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.deleteSong),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppLocalizations.of(context)!.areYouSureDeleteSong),
            const SizedBox(height: 8),
            Text(
              '${AppLocalizations.of(context)!.title}: ${song.title}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            if (song.connectedNfcUuid != null) ...[
              const SizedBox(height: 8),
              Text(
                AppLocalizations.of(
                  context,
                )!.nfcMappingRemoved(song.connectedNfcUuid!),
                style: TextStyle(color: Colors.red[700]),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              AppLocalizations.of(context)!.audioFileDeleted,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          TextButton(
            onPressed: () async {
              // Remove NFC mapping if it exists
              mappingProvider.removeMapping(song.id);

              // Remove song from every folder's songIds list
              final folders = folderProvider.folders
                  .where((f) => f.songIds.contains(song.id))
                  .toList();
              for (final folder in folders) {
                folderProvider.removeSongFromFolder(folder.id, song.id);
                debugPrint(
                  '🗑️ Removed song ${song.id} from folder ${folder.id}',
                );
              }

              // Delete the audio file unless another song still uses it
              await SongFiles.deleteIfUnused(
                song.filePath,
                song.id,
                songProvider.songs,
              );

              // Delete the song
              songProvider.removeSong(song.id);
              if (context.mounted) {
                Navigator.pop(context);
              }
            },
            child: Text(
              AppLocalizations.of(context)!.delete,
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  void _showBackupProgressDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(message),
            ],
          ),
        ),
      ),
    );
  }

  void _showExportPremiumDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.upgradeToPremium),
        content: Text(l10n.exportPremiumRequired),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.later),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await IAPService.instance.buyPremium();
            },
            child: Text(l10n.upgrade),
          ),
        ],
      ),
    );
  }

  void _openShareSend(BuildContext context, {Set<String> folderIds = const {}}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ShareSendPage(initialFolderIds: folderIds, appVersion: _appVersion),
      ),
    );
  }

  void _openShareReceive(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ShareReceivePage(appVersion: _appVersion),
      ),
    );
  }

  Future<void> _exportBackup(BuildContext context) async {
    if (AppConfig.isGooglePlayRelease && !IAPService.instance.isPremium) {
      _showExportPremiumDialog(context);
      return;
    }

    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final roots = Provider.of<FolderProvider>(
      context,
      listen: false,
    ).rootFolders;
    Set<String>? folderIds;
    if (roots.isNotEmpty) {
      final selected = await _showExportSelectionDialog(context, roots);
      if (selected == null || !context.mounted) return;
      if (selected.length < roots.length) folderIds = selected;
    }
    await Provider.of<MusicPlayer>(
      context,
      listen: false,
    ).saveCurrentPosition();
    if (!context.mounted) return;

    _showBackupProgressDialog(context, l10n.creatingBackup);
    String? zipPath;
    try {
      zipPath = await BackupService.instance.createBackupFile(
        appVersion: _appVersion,
        folderIds: folderIds,
      );
    } catch (e) {
      debugPrint('❌ Backup export failed: $e');
      if (context.mounted) Navigator.pop(context);
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.exportBackupFailed(e.toString())),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (context.mounted) Navigator.pop(context);

    try {
      final location = await BackupService.instance.saveBackupFile(zipPath);
      if (location != null) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.exportBackupSuccess(location))),
        );
      }
    } catch (e) {
      debugPrint('❌ Saving backup failed: $e');
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.exportBackupFailed(e.toString())),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Lets the user choose which root folders to export; all are selected by
  /// default. Returns the selected folder IDs, or null if cancelled.
  Future<Set<String>?> _showExportSelectionDialog(
    BuildContext context,
    List<Folder> roots,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final selected = {for (final folder in roots) folder.id};
    return showDialog<Set<String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) {
          final all = selected.length == roots.length;
          return AlertDialog(
            title: Text(l10n.exportSelectTitle),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView(
                shrinkWrap: true,
                children: [
                  CheckboxListTile(
                    tristate: true,
                    value: all ? true : (selected.isEmpty ? false : null),
                    title: Text(l10n.exportEverything),
                    subtitle: Text(l10n.exportEverythingDescription),
                    onChanged: (_) => setState(() {
                      if (all) {
                        selected.clear();
                      } else {
                        selected.addAll(roots.map((f) => f.id));
                      }
                    }),
                  ),
                  const Divider(),
                  for (final folder in roots)
                    CheckboxListTile(
                      value: selected.contains(folder.id),
                      title: Text(folder.name),
                      onChanged: (value) => setState(() {
                        if (value == true) {
                          selected.add(folder.id);
                        } else {
                          selected.remove(folder.id);
                        }
                      }),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(l10n.cancel),
              ),
              ElevatedButton(
                onPressed: selected.isEmpty
                    ? null
                    : () => Navigator.pop(dialogContext, {...selected}),
                child: Text(l10n.exportButton),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmImportBackup(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.importBackupTitle),
        content: Text(l10n.importBackupWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _importBackup(context);
            },
            child: Text(l10n.importButton),
          ),
        ],
      ),
    );
  }

  Future<void> _importBackup(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final folderProvider = Provider.of<FolderProvider>(context, listen: false);
    final reloadData = dataReloader(context);

    void showError(String message) {
      messenger.showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }

    String? zipPath;
    try {
      zipPath = await BackupService.instance.pickBackupFile();
    } catch (e) {
      debugPrint('❌ Picking backup failed: $e');
      showError(l10n.importBackupFailed(e.toString()));
      return;
    }
    if (zipPath == null || !context.mounted) return;

    _showBackupProgressDialog(context, l10n.restoringBackup);
    try {
      final result = await BackupService.instance.importBackup(
        zipPath,
        limits: folderProvider.hasFreeLimits
            ? const ImportLimits(
                maxFolders: FreeLimits.folders,
                maxSongsPerFolder: FreeLimits.songsPerFolder,
              )
            : null,
      );

      await reloadData();

      if (context.mounted) Navigator.pop(context);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            [
              l10n.importBackupSuccess(result.folders, result.songs),
              if (result.unlinkedTags > 0)
                l10n.importBackupTagsUnlinked(result.unlinkedTags),
              if (result.skippedFolders > 0 || result.skippedSongs > 0)
                l10n.importBackupLimitReached(
                  result.skippedFolders,
                  result.skippedSongs,
                ),
            ].join('\n'),
          ),
        ),
      );
    } on InvalidBackupException catch (e) {
      debugPrint('❌ Invalid backup: $e');
      if (context.mounted) Navigator.pop(context);
      showError(l10n.invalidBackupFile);
    } catch (e) {
      debugPrint('❌ Backup import failed: $e');
      if (context.mounted) Navigator.pop(context);
      showError(l10n.importBackupFailed(e.toString()));
    }
  }

  void _showUpgradeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.upgradeToPremium),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppLocalizations.of(context)!.freeVersionLimit,
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Text(
              AppLocalizations.of(context)!.upgradeToUnlock,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.later),
          ),
          ElevatedButton(
            onPressed: () async {
              await IAPService.instance.buyPremium();
              if (!mounted) return;
              if (context.mounted) {
                Navigator.of(context).pop();
              }
            },
            child: Text(AppLocalizations.of(context)!.upgrade),
          ),
        ],
      ),
    );
  }

  void _showStorageDebugDialog(BuildContext context) {
    final storageService = StorageService.instance;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.storageDebug),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(context)!.storageServiceStatus,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                '• ${AppLocalizations.of(context)!.initialized(storageService.isInitialized)}',
              ),
              Text(
                '• ${AppLocalizations.of(context)!.platform(Platform.operatingSystem)}',
              ),
              const SizedBox(height: 16),

              Text(
                AppLocalizations.of(context)!.storageStatistics,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              ...storageService.getStorageStats().entries.map(
                (entry) => Text('• ${entry.key}: ${entry.value}'),
              ),
              const SizedBox(height: 16),

              Text(
                AppLocalizations.of(context)!.iapPremiumStatus,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              if (AppConfig.isGooglePlayRelease) ...[
                Text(
                  '• ${AppLocalizations.of(context)!.premiumStatus(IAPService.instance.isPremium)}',
                ),
              ] else ...[
                Text('• ${AppLocalizations.of(context)!.premiumNotAvailable}'),
              ],
              const SizedBox(height: 16),

              Text(
                AppLocalizations.of(context)!.actions,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton(
                    onPressed: () {
                      storageService.debugStorageStatus();
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            AppLocalizations.of(
                              context,
                            )!.storageDebugInfoLogged,
                          ),
                        ),
                      );
                    },
                    child: Text(AppLocalizations.of(context)!.logDebugInfo),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      if (!context.mounted) return;
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        await storageService.forceReinitialize();
                        if (!context.mounted) return;
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              AppLocalizations.of(
                                context,
                              )!.storageReinitialized,
                            ),
                            backgroundColor: Colors.green,
                          ),
                        );
                      } catch (e) {
                        if (!context.mounted) return;
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              AppLocalizations.of(
                                context,
                              )!.reinitializationFailed(e),
                            ),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
                    child: Text(
                      AppLocalizations.of(context)!.forceReinitialize,
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      if (!context.mounted) return;
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        await storageService.clearAllData();
                        if (!context.mounted) return;
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              AppLocalizations.of(
                                context,
                              )!.allStorageDataCleared,
                            ),
                            backgroundColor: Colors.orange,
                          ),
                        );
                      } catch (e) {
                        if (!context.mounted) return;
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              AppLocalizations.of(context)!.clearFailed(e),
                            ),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
                    child: Text(AppLocalizations.of(context)!.clearAllData),
                  ),
                  if (AppConfig.isGooglePlayRelease) ...[
                    ElevatedButton(
                      onPressed: () {
                        debugPrint(
                          '💾 IAP Premium Status: ${IAPService.instance.isPremium}',
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              AppLocalizations.of(
                                context,
                              )!.premiumStatus(IAPService.instance.isPremium),
                            ),
                          ),
                        );
                      },
                      child: Text(
                        AppLocalizations.of(context)!.logPremiumStatus,
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        if (!mounted) return;
                        final messenger = ScaffoldMessenger.of(context);
                        final localizations = AppLocalizations.of(context)!;
                        try {
                          final box = await Hive.openBox('premium_status');
                          await box.delete('is_premium');
                          debugPrint('🗑️ Premium status cleared');
                          // Refresh the IAP service to get the new value
                          await IAPService.instance.refreshPremiumStatus();
                          if (!mounted) return;
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(localizations.clearPremiumStatus),
                              backgroundColor: Colors.orange,
                            ),
                          );
                        } catch (e) {
                          if (!mounted) return;
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(localizations.clearFailed(e)),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      },
                      child: Text(
                        AppLocalizations.of(context)!.clearPremiumStatus,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.close),
          ),
        ],
      ),
    );
  }

  void _showDebugDialog(BuildContext context) {
    final nfcService = Provider.of<NFCService>(context, listen: false);
    final musicPlayer = Provider.of<MusicPlayer>(context, listen: false);
    final songProvider = Provider.of<SongProvider>(context, listen: false);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.debugInformation),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(context)!.nfcServiceStatus,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                '• ${AppLocalizations.of(context)!.nfcAvailable(nfcService.isNfcAvailable)}',
              ),
              Text(
                '• ${AppLocalizations.of(context)!.nfcScanning(nfcService.isScanning)}',
              ),
              Text(
                '• ${AppLocalizations.of(context)!.currentUuid(nfcService.currentNfcUuid ?? "None")}',
              ),
              const SizedBox(height: 16),

              Text(
                AppLocalizations.of(context)!.musicPlayerStatus,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                '• ${AppLocalizations.of(context)!.currentState(musicPlayer.currentState)}',
              ),
              Text(
                '• ${AppLocalizations.of(context)!.isPlaying(musicPlayer.isPlaying)}',
              ),
              Text(
                '• ${AppLocalizations.of(context)!.isPaused(musicPlayer.isPaused)}',
              ),
              Text(
                '• ${AppLocalizations.of(context)!.currentFile(musicPlayer.currentMusicFilePath ?? "None")}',
              ),
              Text(
                '• ${AppLocalizations.of(context)!.position(musicPlayer.savedPosition)}',
              ),
              const SizedBox(height: 16),

              Text(
                AppLocalizations.of(context)!.songsMappings,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                '• ${AppLocalizations.of(context)!.totalSongs(songProvider.songs.length)}',
              ),
              for (int i = 0; i < songProvider.songs.length; i++)
                Text(
                  '• ${AppLocalizations.of(context)!.songWithUuid(i, songProvider.songs[i].title, songProvider.songs[i].connectedNfcUuid ?? "None")}',
                ),
              const SizedBox(height: 16),

              Text(
                AppLocalizations.of(context)!.flavorInformation,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                '• ${AppLocalizations.of(context)!.githubRelease(AppConfig.isGitHubRelease)}',
              ),
              Text(
                '• ${AppLocalizations.of(context)!.fdroidRelease(AppConfig.isFdroidRelease)}',
              ),
              Text(
                '• ${AppLocalizations.of(context)!.googlePlayRelease(AppConfig.isGooglePlayRelease)}',
              ),
              const SizedBox(height: 16),

              Text(
                AppLocalizations.of(context)!.actions,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton(
                    onPressed: () {
                      final debugInfo = nfcService.getDebugInfo();
                      debugPrint('📊 NFC Debug Info: $debugInfo');
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            AppLocalizations.of(context)!.debugInfoLogged,
                          ),
                        ),
                      );
                    },
                    child: Text(AppLocalizations.of(context)!.logDebugInfo),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      musicPlayer.simulateStateTest();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            AppLocalizations.of(context)!.stateTestLogged,
                          ),
                        ),
                      );
                    },
                    child: Text(AppLocalizations.of(context)!.testPlayerState),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      if (!context.mounted) return;
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        if (nfcService.isScanning) {
                          await nfcService.stopNfcSession();
                        } else {
                          await nfcService.startNfcSession();
                        }
                        if (!context.mounted) return;
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              nfcService.isScanning
                                  ? AppLocalizations.of(
                                      context,
                                    )!.nfcScanningStarted
                                  : AppLocalizations.of(
                                      context,
                                    )!.nfcScanningStopped,
                            ),
                          ),
                        );
                      } catch (e) {
                        if (!context.mounted) return;
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              AppLocalizations.of(
                                context,
                              )!.nfcOperationFailed(e),
                            ),
                          ),
                        );
                      }
                    },
                    child: Text(
                      nfcService.isScanning
                          ? AppLocalizations.of(context)!.stopNfc
                          : AppLocalizations.of(context)!.startNfc,
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      nfcService.forceProcessCurrentUuid();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            AppLocalizations.of(context)!.forceProcessedUuid,
                          ),
                        ),
                      );
                    },
                    child: Text(AppLocalizations.of(context)!.forceProcessUuid),
                  ),
                  if (kDebugMode)
                    ElevatedButton(
                      onPressed: () async {
                        await TutorialService.instance.resetTutorial();
                        if (!mounted) return;
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                AppLocalizations.of(context)!.tutorialReset,
                              ),
                            ),
                          );
                        }
                      },
                      child: Text(AppLocalizations.of(context)!.resetTutorial),
                    ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.close),
          ),
        ],
      ),
    );
  }

  Future<void> _initializeTutorial() async {
    await TutorialService.instance.initialize();
    if (TutorialService.instance.shouldShowTutorial) {
      // Wait for the first frame to be rendered so keys are available
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        final folderProvider = Provider.of<FolderProvider>(
          context,
          listen: false,
        );
        final targets = createTutorialTargets(
          context: context,
          addFolderButtonKey: folderProvider.folders.isEmpty
              ? _addFolderButtonKey
              : null,
          addSongButtonKey: folderProvider.folders.isNotEmpty
              ? _addSongButtonKey
              : null,
        );

        if (targets.isNotEmpty) {
          showTutorial(
            context: context,
            targets: targets,
            onFinish: () {
              // Only mark as shown if we've shown the Add Audio File step
              if (folderProvider.folders.isNotEmpty) {
                TutorialService.instance.markTutorialShown();
              }
            },
            onSkip: () {
              // Mark as shown if they skip
              TutorialService.instance.markTutorialShown();
            },
          );
        }
      });
    }
  }

  String _getDisplayName(String? path) {
    if (path == null || path.isEmpty) return 'Unknown';
    return p.basename(path);
  }

  Future<bool> _isValidAudioFile(String path) async {
    if (path.isEmpty) return false;

    // Check if it's a content URI (from Android intent) or a file path
    if (path.startsWith('content://')) {
      return true;
    }

    final file = File(path);
    if (!await file.exists()) return false;

    final extension = p.extension(path).toLowerCase();
    final validExtensions = ['.mp3', '.m4a', '.m4b', '.wav', '.ogg', '.flac', '.aac'];
    return validExtensions.contains(extension);
  }

  void _openVoiceRecorderApp(BuildContext context) async {
    const packageName = 'org.fossify.voicerecorder';

    // Try to open the app first
    final appOpened = await AudioIntentService().openApp(packageName);
    if (appOpened) return;

    // If app not found, open the store/github URL
    String url;
    if (AppConfig.isGooglePlayRelease) {
      url = 'https://play.google.com/store/apps/details?id=$packageName';
    } else if (AppConfig.isFdroidRelease) {
      url = 'https://f-droid.org/en/packages/$packageName/';
    } else {
      url = 'https://github.com/FossifyOrg/Voice-Recorder/releases';
    }

    final uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        throw 'Could not launch $url';
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.failedToOpenLink(e.toString()),
            ),
          ),
        );
      }
    }
  }
}

class _DialogState {
  bool isOpen = true;
}
