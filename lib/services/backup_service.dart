import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:archive/archive_io.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../nfc/nfc_music_mapping.dart';
import '../storage/folder.dart';
import '../storage/song.dart';
import '../storage/storage_service.dart';

/// Thrown when a selected file is not a valid NFC Radio backup.
class InvalidBackupException implements Exception {
  final String message;
  InvalidBackupException(this.message);

  @override
  String toString() => message;
}

/// Outcome of [BackupService.importBackup].
class BackupImportResult {
  final int folders;
  final int songs;

  /// Imported NFC tag connections that were removed because the tag is
  /// already connected to existing data.
  final int unlinkedTags;

  /// Folders and songs of the backup left out because of [ImportLimits].
  final int skippedFolders;
  final int skippedSongs;

  const BackupImportResult({
    required this.folders,
    required this.songs,
    required this.unlinkedTags,
    this.skippedFolders = 0,
    this.skippedSongs = 0,
  });
}

/// Upper bounds an import must not exceed, e.g. the limits of the free
/// Google Play version.
class ImportLimits {
  /// Maximum number of folders (including subfolders) after the import.
  final int maxFolders;
  final int maxSongsPerFolder;

  const ImportLimits({
    required this.maxFolders,
    required this.maxSongsPerFolder,
  });
}

/// Creates ZIP backups containing audio files, folders, NFC mappings and
/// settings of the app, and imports them into the existing data.
class BackupService {
  static const String _channelName = 'com.trapplab.nfc_radio/audio_picker';
  static const String _formatId = 'nfc_radio_backup';
  static const int _formatVersion = 1;
  static const String _dataEntryName = 'backup.json';
  static const String _audioPrefix = 'audio';
  static const String _importDirName = 'imported_audio';
  static const String _tutorialBoxName = 'tutorial';

  static final BackupService _instance = BackupService._internal();
  factory BackupService() => _instance;
  BackupService._internal();

  static BackupService get instance => _instance;

  final MethodChannel _channel = const MethodChannel(_channelName);

  /// Default file name for a new backup, e.g. nfc_radio_backup_2026-12-16.zip
  String get defaultFileName {
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return 'nfc_radio_backup_${now.year}-${two(now.month)}-${two(now.day)}.zip';
  }

  // ========== EXPORT ==========

  /// Creates the backup ZIP in the temporary directory and returns its path.
  ///
  /// Without [folderIds] everything is exported. Otherwise only these folders
  /// (with their subfolders), their songs and NFC mappings are exported, and
  /// no settings.
  Future<String> createBackupFile({
    String? appVersion,
    Set<String>? folderIds,
  }) async {
    final storage = StorageService.instance;
    var folders = storage.getAllFolders();
    var songs = storage.getAllSongs();
    var mappings = storage.getAllMappings();
    final partial = folderIds != null;
    if (partial) {
      final included = {...folderIds};
      for (final folder in folders) {
        if (included.contains(folder.parentFolderId)) included.add(folder.id);
      }
      folders = folders.where((f) => included.contains(f.id)).toList();
      final songIds = {for (final f in folders) ...f.songIds};
      songs = songs.where((s) => songIds.contains(s.id)).toList();
      mappings = mappings.where((m) => songIds.contains(m.songId)).toList();
    }

    final tempDir = await getTemporaryDirectory();
    final zipPath = p.join(tempDir.path, defaultFileName);
    final zipFile = File(zipPath);
    if (await zipFile.exists()) {
      await zipFile.delete();
    }

    final encoder = ZipFileEncoder();
    encoder.create(zipPath, level: ZipFileEncoder.store);
    try {
      final songsJson = <Map<String, dynamic>>[];
      for (final song in songs) {
        final json = song.toJson();
        String? archivePath;
        if (song.filePath.isNotEmpty) {
          final file = File(song.filePath);
          if (await file.exists()) {
            archivePath =
                '$_audioPrefix/${_safeSegment(song.id)}/${_safeFileName(p.basename(song.filePath))}';
            await encoder.addFile(file, archivePath);
          } else {
            debugPrint(
              '⚠️ Backup: audio file missing for "${song.title}": ${song.filePath}',
            );
          }
        }
        json['archivePath'] = archivePath;
        songsJson.add(json);
      }

      final data = <String, dynamic>{
        'format': _formatId,
        'formatVersion': _formatVersion,
        'appVersion': appVersion,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'songs': songsJson,
        'folders': folders.map((f) => f.toJson()).toList(),
        'mappings': mappings.map((m) => m.toJson()).toList(),
        'settings': partial
            ? <String, dynamic>{}
            : _encodableMap(storage.getAllSettings()),
        'tutorial': partial
            ? <String, dynamic>{}
            : _encodableMap(await _readBox(_tutorialBoxName)),
      };

      encoder.addArchiveFile(
        ArchiveFile.string(
          _dataEntryName,
          const JsonEncoder.withIndent('  ').convert(data),
        ),
      );
      await encoder.close();
    } catch (e) {
      try {
        await encoder.close();
      } catch (_) {}
      if (await zipFile.exists()) {
        await zipFile.delete();
      }
      rethrow;
    }

    debugPrint('💾 Backup created: $zipPath (${await zipFile.length()} bytes)');
    return zipPath;
  }

  /// Lets the user choose a destination and stores the backup there.
  /// Returns the destination description, or null if the user cancelled.
  Future<String?> saveBackupFile(String sourcePath) async {
    final fileName = p.basename(sourcePath);
    try {
      if (Platform.isAndroid) {
        final saved = await _channel.invokeMethod<bool>('saveBackup', {
          'sourcePath': sourcePath,
          'fileName': fileName,
        });
        return saved == true ? fileName : null;
      }

      Directory? targetDir;
      try {
        targetDir = await getDownloadsDirectory();
      } catch (_) {
        targetDir = null;
      }
      targetDir ??= await getApplicationDocumentsDirectory();
      final targetPath = p.join(targetDir.path, fileName);
      await File(sourcePath).copy(targetPath);
      return targetPath;
    } finally {
      final source = File(sourcePath);
      if (await source.exists()) {
        await source.delete();
      }
    }
  }

  // ========== IMPORT ==========

  /// Lets the user pick a backup file. Returns a local path to a copy of the
  /// file, or null if the user cancelled.
  Future<String?> pickBackupFile() async {
    if (!Platform.isAndroid) {
      throw UnsupportedError('Backup import is only supported on Android');
    }
    return _channel.invokeMethod<String>('pickBackup');
  }

  /// Adds the content of the backup at [zipPath] to the existing data.
  ///
  /// Existing folders, songs, NFC connections and settings are kept:
  /// imported items get new IDs where they clash with existing ones, NFC tags
  /// that are already connected to existing data are unlinked from the
  /// imported items, and only settings that are not set yet are taken over.
  ///
  /// With [limits], only as many folders and songs per folder are imported
  /// as fit; the rest is skipped (and its audio files are not extracted).
  Future<BackupImportResult> importBackup(
    String zipPath, {
    ImportLimits? limits,
  }) async {
    final input = InputFileStream(zipPath);
    final stagingDir = Directory(
      p.join(
        (await _audioBaseDirectory()).path,
        _importDirName,
        DateTime.now().millisecondsSinceEpoch.toString(),
      ),
    );
    _DataSnapshot? snapshot;

    try {
      final Archive archive;
      try {
        archive = ZipDecoder().decodeStream(input);
      } catch (e) {
        throw InvalidBackupException('Not a ZIP file: $e');
      }

      final dataEntry = archive.findFile(_dataEntryName);
      if (dataEntry == null || !dataEntry.isFile) {
        throw InvalidBackupException('$_dataEntryName missing');
      }

      final Map<String, dynamic> data;
      try {
        data =
            jsonDecode(utf8.decode(dataEntry.readBytes() ?? Uint8List(0)))
                as Map<String, dynamic>;
      } catch (e) {
        throw InvalidBackupException('Invalid $_dataEntryName: $e');
      }

      if (data['format'] != _formatId) {
        throw InvalidBackupException('Unknown backup format');
      }
      final version = data['formatVersion'];
      if (version is! int || version > _formatVersion) {
        throw InvalidBackupException('Unsupported backup version: $version');
      }

      final List<Song> songs;
      List<Folder> folders;
      var skippedFolders = 0;
      var skippedSongs = 0;
      try {
        folders = (data['folders'] as List? ?? const [])
            .map(
              (raw) => Folder.fromJson(Map<String, dynamic>.from(raw as Map)),
            )
            .toList();
        final songJsons = [
          for (final raw in (data['songs'] as List? ?? const []))
            Map<String, dynamic>.from(raw as Map),
        ];

        Set<String>? allowedSongIds;
        if (limits != null) {
          final limited = _applyLimits(
            folders,
            {for (final json in songJsons) json['id'] as String},
            StorageService.instance.getAllFolders().length,
            limits,
          );
          skippedFolders = folders.length - limited.folders.length;
          folders = limited.folders;
          allowedSongIds = limited.songIds;
        }

        songs = [];
        for (final json in songJsons) {
          final song = Song.fromJson(json);
          if (allowedSongIds != null && !allowedSongIds.contains(song.id)) {
            skippedSongs++;
            continue;
          }
          song.filePath = '';
          final archivePath = json['archivePath'] as String?;
          if (archivePath != null) {
            final entry = archive.findFile(archivePath);
            if (entry != null && entry.isFile) {
              song.filePath = await _extractEntry(entry, stagingDir, song.id);
            } else {
              debugPrint('⚠️ Restore: missing audio entry $archivePath');
            }
          }
          songs.add(song);
        }
      } on InvalidBackupException {
        rethrow;
      } on FileSystemException {
        rethrow;
      } catch (e) {
        throw InvalidBackupException('Invalid backup content: $e');
      }

      final settings = _sanitizeSettings(data['settings']);
      final tutorial = _sanitizeTutorial(data['tutorial']);

      snapshot = await _takeSnapshot();
      final merge = _prepareMerge(snapshot, songs, folders);

      final storage = StorageService.instance;
      await storage.saveSongs(merge.songs);
      await storage.saveFolders(merge.folders);
      await storage.saveMappings(merge.mappings);
      for (final entry in settings.entries) {
        if (!snapshot.settings.containsKey(entry.key)) {
          await storage.saveSetting(entry.key, entry.value);
        }
      }
      final tutorialBox = await Hive.openBox<dynamic>(_tutorialBoxName);
      for (final entry in tutorial.entries) {
        if (!snapshot.tutorial.containsKey(entry.key)) {
          await tutorialBox.put(entry.key, entry.value);
        }
      }

      debugPrint(
        '✅ Backup imported: ${merge.songs.length} songs, ${merge.folders.length} folders, ${merge.unlinkedTags} NFC tags unlinked, $skippedFolders folders and $skippedSongs songs skipped (limits)',
      );
      return BackupImportResult(
        folders: merge.folders.length,
        songs: merge.songs.length,
        unlinkedTags: merge.unlinkedTags,
        skippedFolders: skippedFolders,
        skippedSongs: skippedSongs,
      );
    } catch (e) {
      var canDiscardStaging = true;
      if (snapshot != null) {
        try {
          await _writeData(
            songs: snapshot.songs,
            folders: snapshot.folders,
            mappings: snapshot.mappings,
            settings: snapshot.settings,
            tutorial: snapshot.tutorial,
          );
          debugPrint('↩️ Import failed, previous data was restored');
        } catch (rollbackError) {
          canDiscardStaging = false;
          debugPrint('❌ Rollback after failed import failed: $rollbackError');
        }
      }
      if (canDiscardStaging && await stagingDir.exists()) {
        await stagingDir.delete(recursive: true);
      }
      rethrow;
    } finally {
      await input.close();
      if (Platform.isAndroid) {
        final picked = File(zipPath);
        if (await picked.exists()) {
          await picked.delete();
        }
      }
    }
  }

  // ========== HELPERS ==========

  /// Keeps as many backup folders as fit next to [existingFolderCount]
  /// existing ones (top-level folders in order, each followed by its
  /// subfolders, so a subfolder is never kept without its parent) and at most
  /// [ImportLimits.maxSongsPerFolder] songs per folder. Returns the kept
  /// folders and the IDs of the songs they contain.
  ({List<Folder> folders, Set<String> songIds}) _applyLimits(
    List<Folder> folders,
    Set<String> backupSongIds,
    int existingFolderCount,
    ImportLimits limits,
  ) {
    final ids = {for (final f in folders) f.id};
    int byPosition(Folder a, Folder b) => a.position.compareTo(b.position);
    final ordered = <Folder>[];
    final visited = <String>{};
    void visit(Folder folder) {
      if (!visited.add(folder.id)) return;
      ordered.add(folder);
      final children =
          folders.where((f) => f.parentFolderId == folder.id).toList()
            ..sort(byPosition);
      children.forEach(visit);
    }

    final roots =
        folders
            .where(
              (f) => f.parentFolderId == null || !ids.contains(f.parentFolderId),
            )
            .toList()
          ..sort(byPosition);
    roots.forEach(visit);

    final remaining = max(0, limits.maxFolders - existingFolderCount);
    final kept = [
      for (final folder in ordered.take(remaining))
        folder.copyWith(
          songIds: folder.songIds
              .where(backupSongIds.contains)
              .take(limits.maxSongsPerFolder)
              .toList(),
        ),
    ];
    return (
      folders: kept,
      songIds: {for (final f in kept) ...f.songIds},
    );
  }

  /// Makes imported data fit next to [existing]: gives clashing IDs new ones,
  /// unlinks NFC tags already used by existing data, puts imported root
  /// folders after the existing ones and derives the NFC mappings from the
  /// imported songs.
  ({
    List<Song> songs,
    List<Folder> folders,
    List<NFCMusicMapping> mappings,
    int unlinkedTags,
  })
  _prepareMerge(_DataSnapshot existing, List<Song> songs, List<Folder> folders) {
    const uuid = Uuid();
    final usedTags = <String>{
      for (final f in existing.folders)
        if (f.connectedNfcUuid != null) f.connectedNfcUuid!,
      for (final s in existing.songs)
        if (s.connectedNfcUuid != null) s.connectedNfcUuid!,
      for (final m in existing.mappings) m.nfcUuid,
    };
    var unlinkedTags = 0;

    final existingSongIds = {for (final s in existing.songs) s.id};
    final songIdMap = <String, String>{};
    for (final song in songs) {
      if (existingSongIds.contains(song.id)) {
        final newId = uuid.v4();
        songIdMap[song.id] = newId;
        song.id = newId;
      }
      final tag = song.connectedNfcUuid;
      if (tag != null && usedTags.contains(tag)) {
        song.connectedNfcUuid = null;
        unlinkedTags++;
      }
    }
    final importedSongIds = {for (final s in songs) s.id};

    final existingFolderIds = {for (final f in existing.folders) f.id};
    final backupFolderIds = {for (final f in folders) f.id};
    final folderIdMap = {
      for (final f in folders)
        if (existingFolderIds.contains(f.id)) f.id: uuid.v4(),
    };
    bool isRoot(Folder f) =>
        f.parentFolderId == null || !backupFolderIds.contains(f.parentFolderId);
    final roots = folders.where(isRoot).toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    final firstRootPosition = existing.folders
        .where((f) => f.parentFolderId == null)
        .length;
    final rootPositions = {
      for (var i = 0; i < roots.length; i++) roots[i].id: firstRootPosition + i,
    };

    final mergedFolders = [
      for (final folder in folders)
        () {
          final tag = folder.connectedNfcUuid;
          final unlink = tag != null && usedTags.contains(tag);
          if (unlink) unlinkedTags++;
          final parent = folder.parentFolderId;
          return folder.copyWith(
            id: folderIdMap[folder.id] ?? folder.id,
            songIds: [
              for (final id in folder.songIds)
                if (importedSongIds.contains(songIdMap[id] ?? id))
                  songIdMap[id] ?? id,
            ],
            position: rootPositions[folder.id] ?? folder.position,
            parentFolderId: () =>
                isRoot(folder) ? null : (folderIdMap[parent] ?? parent),
            connectedNfcUuid: () => unlink ? null : tag,
          );
        }(),
    ];

    final mappings = [
      for (final song in songs)
        if (song.connectedNfcUuid != null)
          NFCMusicMapping(nfcUuid: song.connectedNfcUuid!, songId: song.id),
    ];

    return (
      songs: songs,
      folders: mergedFolders,
      mappings: mappings,
      unlinkedTags: unlinkedTags,
    );
  }

  static const Map<String, Type> _settingTypes = {
    'filter_audio_only': bool,
    'use_system_overlay': bool,
    'show_audio_controls_on_lockscreen': bool,
    'pause_on_tag_removal': bool,
    'auto_sleep_timer_enabled': bool,
    'auto_sleep_timer_restrict_hours': bool,
    'sleep_timer_duration_minutes': int,
    'auto_sleep_timer_start_hour': int,
    'auto_sleep_timer_end_hour': int,
    'theme_color': int,
  };

  static const Set<int> _sleepTimerDurations = {5, 10, 15, 30, 45, 60, 90};

  static const Set<String> _tutorialKeys = {
    'onboarding_shown',
    'song_dialog_tutorial_shown',
    'nfc_connection_tutorial_shown',
    'settings_tutorial_shown',
  };

  /// Keeps only known settings with valid types and ranges.
  Map<String, dynamic> _sanitizeSettings(dynamic raw) {
    final result = <String, dynamic>{};
    if (raw is! Map) return result;
    raw.forEach((key, value) {
      final type = _settingTypes[key];
      final bool valid;
      if (type == bool) {
        valid = value is bool;
      } else if (type == int) {
        valid = value is int && _isValidIntSetting(key as String, value);
      } else {
        valid = false;
      }
      if (valid) {
        result[key as String] = value;
      } else {
        debugPrint('⚠️ Restore: ignoring invalid setting "$key": $value');
      }
    });
    return result;
  }

  bool _isValidIntSetting(String key, int value) {
    switch (key) {
      case 'sleep_timer_duration_minutes':
        return _sleepTimerDurations.contains(value);
      case 'auto_sleep_timer_start_hour':
      case 'auto_sleep_timer_end_hour':
        return value >= 0 && value <= 23;
      case 'theme_color':
        return value >= 0 && value <= 0xFFFFFFFF;
      default:
        return true;
    }
  }

  /// Keeps only known tutorial flags with boolean values.
  Map<String, dynamic> _sanitizeTutorial(dynamic raw) {
    final result = <String, dynamic>{};
    if (raw is! Map) return result;
    raw.forEach((key, value) {
      if (_tutorialKeys.contains(key) && value is bool) {
        result[key as String] = value;
      }
    });
    return result;
  }

  Future<_DataSnapshot> _takeSnapshot() async {
    final storage = StorageService.instance;
    return _DataSnapshot(
      songs: storage
          .getAllSongs()
          .map((s) => Song.fromJson(s.toJson()))
          .toList(),
      folders: storage
          .getAllFolders()
          .map((f) => Folder.fromJson(f.toJson()))
          .toList(),
      mappings: storage
          .getAllMappings()
          .map((m) => NFCMusicMapping.fromJson(m.toJson()))
          .toList(),
      settings: storage.getAllSettings(),
      tutorial: await _readBox(_tutorialBoxName),
    );
  }

  Future<void> _writeData({
    required List<Song> songs,
    required List<Folder> folders,
    required List<NFCMusicMapping> mappings,
    required Map<String, dynamic> settings,
    required Map<String, dynamic> tutorial,
  }) async {
    final storage = StorageService.instance;
    await storage.clearSongs();
    await storage.clearMappings();
    await storage.clearFolders();
    await storage.saveSongs(songs);
    await storage.saveFolders(folders);
    await storage.saveMappings(mappings);
    await storage.replaceAllSettings(settings);
    await _replaceBox(_tutorialBoxName, tutorial);
  }

  Future<String> _extractEntry(
    ArchiveFile entry,
    Directory stagingDir,
    String songId,
  ) async {
    final targetDir = Directory(p.join(stagingDir.path, _safeSegment(songId)));
    await targetDir.create(recursive: true);
    final targetPath = p.join(
      targetDir.path,
      _safeFileName(p.basename(entry.name)),
    );
    final output = OutputFileStream(targetPath);
    try {
      entry.writeContent(output);
    } finally {
      await output.close();
    }
    return targetPath;
  }

  Future<Directory> _audioBaseDirectory() async {
    return Platform.isLinux
        ? await getApplicationSupportDirectory()
        : await getApplicationDocumentsDirectory();
  }

  Future<Map<String, dynamic>> _readBox(String name) async {
    final box = await Hive.openBox<dynamic>(name);
    return {for (final key in box.keys) key.toString(): box.get(key)};
  }

  Future<void> _replaceBox(String name, Map<String, dynamic> values) async {
    final box = await Hive.openBox<dynamic>(name);
    await box.clear();
    await box.putAll(values);
  }

  Map<String, dynamic> _encodableMap(Map<String, dynamic> source) {
    final result = <String, dynamic>{};
    source.forEach((key, value) {
      try {
        jsonEncode(value);
        result[key] = value;
      } catch (_) {
        debugPrint('⚠️ Backup: skipping non-serializable value for "$key"');
      }
    });
    return result;
  }

  String _safeSegment(String value) =>
      value.replaceAll(RegExp(r'[^A-Za-z0-9_\-]'), '_');

  String _safeFileName(String value) {
    final cleaned = value.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_');
    if (cleaned.isEmpty || cleaned == '.' || cleaned == '..') return 'audio';
    return cleaned;
  }
}

class _DataSnapshot {
  final List<Song> songs;
  final List<Folder> folders;
  final List<NFCMusicMapping> mappings;
  final Map<String, dynamic> settings;
  final Map<String, dynamic> tutorial;

  _DataSnapshot({
    required this.songs,
    required this.folders,
    required this.mappings,
    required this.settings,
    required this.tutorial,
  });
}
