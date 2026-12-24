import 'package:flutter/material.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:collection/collection.dart';
import 'package:uuid/uuid.dart';
import '../l10n/app_localizations.dart';
import 'song.dart';
import 'song_files.dart';
import 'storage_service.dart';
import '../config/config.dart';
import '../iap/iap_service.dart';

part 'folder.g.dart';

/// What scanning a tag of a folder (or of a song inside it) does.
enum NfcTagMode {
  /// Each scan toggles play/pause.
  togglePlayPause,

  /// Each scan of the playing folder skips to the next track; for a song tag
  /// the song restarts from the beginning.
  nextTrack,

  /// Placing the tag plays/resumes, removing it pauses.
  playWhilePresent,
}

/// Limits of the free Google Play version.
abstract final class FreeLimits {
  static const int folders = 2;
  static const int songsPerFolder = 6;
}

/// Reads [Folder.nfcTagModeName] values that a pre-release build stored as
/// an enum with its own adapter (typeId 3, one byte = enum index). Without
/// it, such boxes cannot be opened. Strings are written as a Hive built-in
/// type, so this adapter is only ever used for reading.
class LegacyNfcTagModeAdapter extends TypeAdapter<String> {
  @override
  final int typeId = 3;

  @override
  String read(BinaryReader reader) {
    final index = reader.readByte();
    return (index < NfcTagMode.values.length
            ? NfcTagMode.values[index]
            : NfcTagMode.togglePlayPause)
        .name;
  }

  @override
  void write(BinaryWriter writer, String obj) {
    writer.writeByte(NfcTagMode.values.asNameMap()[obj]?.index ?? 0);
  }
}

@HiveType(typeId: 2)
class Folder extends HiveObject {
  // defaultValues keep reading folders saved by older app versions
  // the same way the previous (hand-tuned) adapter did.
  @HiveField(0, defaultValue: '')
  String id;

  @HiveField(1, defaultValue: 'New Folder')
  String name;

  @HiveField(2, defaultValue: <String>[])
  List<String> songIds;

  @HiveField(3)
  bool isExpanded;

  @HiveField(4)
  int position;

  @HiveField(5)
  String? connectedNfcUuid;

  @HiveField(6)
  bool isShuffleEnabled;

  @HiveField(7)
  bool isLoopPlaylistEnabled;

  @HiveField(8)
  int? lastPlayedSongIndex;

  @HiveField(9)
  int? lastPlayedPositionMs;

  /// Legacy flag (before [nfcTagMode] existed). Only read to migrate old data.
  @HiveField(10)
  bool nfcSkipsToNext;

  @HiveField(11)
  String? parentFolderId;

  /// [NfcTagMode] name. Stored as a plain string (no custom adapter) so
  /// older app versions can still open the box after a downgrade.
  /// Null for folders saved before tag modes existed; these are migrated by
  /// [FolderProvider] on load.
  @HiveField(12)
  String? nfcTagModeName;

  /// Stored mode, null if not migrated yet. Use [tagMode] for the effective
  /// mode.
  NfcTagMode? get nfcTagMode => NfcTagMode.values.asNameMap()[nfcTagModeName];

  NfcTagMode get tagMode =>
      nfcTagMode ??
      (nfcSkipsToNext ? NfcTagMode.nextTrack : NfcTagMode.togglePlayPause);

  Folder({
    required this.id,
    required this.name,
    this.songIds = const [],
    this.isExpanded = false,
    this.position = 0,
    this.connectedNfcUuid,
    this.isShuffleEnabled = false,
    this.isLoopPlaylistEnabled = false,
    this.lastPlayedSongIndex,
    this.lastPlayedPositionMs,
    this.nfcSkipsToNext = false,
    this.parentFolderId,
    NfcTagMode? nfcTagMode,
    String? nfcTagModeName,
  }) : nfcTagModeName = nfcTagMode?.name ?? nfcTagModeName;

  Folder copyWith({
    String? id,
    String? name,
    List<String>? songIds,
    bool? isExpanded,
    int? position,
    String? Function()? connectedNfcUuid,
    bool? isShuffleEnabled,
    bool? isLoopPlaylistEnabled,
    int? Function()? lastPlayedSongIndex,
    int? Function()? lastPlayedPositionMs,
    bool? nfcSkipsToNext,
    String? Function()? parentFolderId,
    NfcTagMode? nfcTagMode,
  }) {
    return Folder(
      id: id ?? this.id,
      name: name ?? this.name,
      songIds: songIds ?? this.songIds,
      isExpanded: isExpanded ?? this.isExpanded,
      position: position ?? this.position,
      connectedNfcUuid: connectedNfcUuid != null
          ? connectedNfcUuid()
          : this.connectedNfcUuid,
      isShuffleEnabled: isShuffleEnabled ?? this.isShuffleEnabled,
      isLoopPlaylistEnabled:
          isLoopPlaylistEnabled ?? this.isLoopPlaylistEnabled,
      lastPlayedSongIndex: lastPlayedSongIndex != null
          ? lastPlayedSongIndex()
          : this.lastPlayedSongIndex,
      lastPlayedPositionMs: lastPlayedPositionMs != null
          ? lastPlayedPositionMs()
          : this.lastPlayedPositionMs,
      nfcSkipsToNext: nfcSkipsToNext ?? this.nfcSkipsToNext,
      parentFolderId: parentFolderId != null
          ? parentFolderId()
          : this.parentFolderId,
      nfcTagMode: nfcTagMode ?? this.nfcTagMode,
    );
  }

  // Convert the folder to a JSON map
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'songIds': songIds,
    'isExpanded': isExpanded,
    'position': position,
    'connectedNfcUuid': connectedNfcUuid,
    'isShuffleEnabled': isShuffleEnabled,
    'isLoopPlaylistEnabled': isLoopPlaylistEnabled,
    'lastPlayedSongIndex': lastPlayedSongIndex,
    'lastPlayedPositionMs': lastPlayedPositionMs,
    'nfcSkipsToNext': nfcSkipsToNext,
    'parentFolderId': parentFolderId,
    'nfcTagMode': nfcTagMode?.name,
  };

  // Create a folder from a JSON map
  factory Folder.fromJson(Map<String, dynamic> json) => Folder(
    id: json['id'],
    name: json['name'],
    songIds: List<String>.from(json['songIds'] ?? []),
    isExpanded: json['isExpanded'] ?? false,
    position: json['position'] ?? 0,
    connectedNfcUuid: json['connectedNfcUuid'],
    isShuffleEnabled: json['isShuffleEnabled'] ?? false,
    isLoopPlaylistEnabled: json['isLoopPlaylistEnabled'] ?? false,
    lastPlayedSongIndex: json['lastPlayedSongIndex'],
    lastPlayedPositionMs: json['lastPlayedPositionMs'],
    nfcSkipsToNext: json['nfcSkipsToNext'] ?? false,
    parentFolderId: json['parentFolderId'],
    nfcTagMode: NfcTagMode.values.asNameMap()[json['nfcTagMode']],
  );
}

class FolderProvider with ChangeNotifier {
  final List<Folder> _folders = [];
  final StorageService _storageService = StorageService.instance;
  bool _isInitialized = false;

  List<Folder> get folders => _folders;
  bool get isInitialized => _isInitialized;

  // ========== HIERARCHY HELPERS ==========

  /// Root-level folders (no parent), sorted by position
  List<Folder> get rootFolders =>
      (_folders.where((f) => f.parentFolderId == null).toList()
        ..sort((a, b) => a.position.compareTo(b.position)));

  /// Child folders of a given parent, sorted by position
  List<Folder> getChildFolders(String parentId) =>
      (_folders.where((f) => f.parentFolderId == parentId).toList()
        ..sort((a, b) => a.position.compareTo(b.position)));

  /// Returns true if the folder has at least one child subfolder
  bool isGroupFolder(String folderId) =>
      _folders.any((f) => f.parentFolderId == folderId);

  /// Check if premium is unlocked via IAP
  /// GitHub and F-Droid flavors are always unlimited
  bool get isPremiumUnlocked {
    // Only Google Play flavor uses IAP; GitHub/F-Droid are always unlocked
    if (!AppConfig.isGooglePlayRelease) return true;

    return IAPService.instance.isPremium;
  }

  /// Whether the limits of the free Google Play version apply.
  bool get hasFreeLimits => AppConfig.isGooglePlayRelease && !isPremiumUnlocked;

  /// Check if the folder limit is reached
  bool isFolderLimitReached() {
    // GitHub and F-Droid are always unrestricted
    if (AppConfig.isFdroidRelease || AppConfig.isGitHubRelease) return false;

    // Google Play: restricted unless premium unlocked
    return AppConfig.isGooglePlayRelease &&
        !isPremiumUnlocked &&
        _folders.length >= FreeLimits.folders;
  }

  /// Check if the song limit is reached for a specific folder
  bool isSongLimitReached(String folderId) {
    // GitHub and F-Droid are always unrestricted
    if (AppConfig.isFdroidRelease || AppConfig.isGitHubRelease) return false;

    // Google Play: restricted unless premium unlocked
    if (AppConfig.isGooglePlayRelease && !isPremiumUnlocked) {
      final folderIndex = _folders.indexWhere(
        (folder) => folder.id == folderId,
      );
      if (folderIndex != -1) {
        return _folders[folderIndex].songIds.length >=
            FreeLimits.songsPerFolder;
      }
    }
    return false;
  }

  /// Show the folder limit dialog
  void showFolderLimitDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(AppLocalizations.of(context)!.limitReached),
          content: Text(AppLocalizations.of(context)!.folderLimitReached),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            if (AppConfig.isGooglePlayRelease)
              ElevatedButton(
                onPressed: () async {
                  Navigator.of(context).pop();
                  await IAPService.instance.buyPremium();
                },
                child: Text(AppLocalizations.of(context)!.upgrade),
              ),
          ],
        );
      },
    );
  }

  /// Show the song limit dialog
  void showSongLimitDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(AppLocalizations.of(context)!.limitReached),
          content: Text(AppLocalizations.of(context)!.songLimitReached),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            if (AppConfig.isGooglePlayRelease)
              ElevatedButton(
                onPressed: () async {
                  Navigator.of(context).pop();
                  await IAPService.instance.buyPremium();
                },
                child: Text(AppLocalizations.of(context)!.upgrade),
              ),
          ],
        );
      },
    );
  }

  /// Initialize the provider by loading folders from storage
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      debugPrint('📁 ===== FOLDERPROVIDER INITIALIZATION STARTED =====');

      // Initialize storage service if not already done
      debugPrint('📁 Initializing storage service...');
      await _storageService.initialize();
      debugPrint('📁 Storage service initialized');

      // Listen to IAPService premium status changes
      if (AppConfig.isGooglePlayRelease) {
        IAPService.instance.addListener(_onPremiumChanged);
      }

      // Load folders from storage
      debugPrint('📁 Loading folders from storage...');
      final storedFolders = _storageService.getAllFolders();
      debugPrint('📁 Loaded ${storedFolders.length} folders from storage');

      // Sort folders by position
      storedFolders.sort((a, b) => a.position.compareTo(b.position));

      _folders.clear();
      _folders.addAll(storedFolders);

      // Log each folder for debugging
      if (_folders.isNotEmpty) {
        debugPrint('📁 Folders in provider:');
        for (int i = 0; i < _folders.length; i++) {
          final folder = _folders[i];
          debugPrint(
            '📁   $i: "${folder.name}" (ID: ${folder.id}) - Songs: ${folder.songIds.length} - Expanded: ${folder.isExpanded} - Position: ${folder.position}',
          );
        }
      } else {
        debugPrint('📁 No folders found in storage');
      }

      _isInitialized = true;
      await _migrateNfcTagModes();

      debugPrint(
        '✅ FolderProvider initialized with ${_folders.length} folders',
      );
      debugPrint('📁 ===== FOLDERPROVIDER INITIALIZATION COMPLETED =====');
      notifyListeners();
    } catch (e, stackTrace) {
      debugPrint('❌ Failed to initialize FolderProvider: $e');
      debugPrint('❌ Stack trace: $stackTrace');
      // Continue with empty list if storage fails
      _isInitialized = true;
      notifyListeners();
    }
  }

  /// Reload all folders from storage, e.g. after a backup was restored
  Future<void> reload() async {
    final storedFolders = _storageService.getAllFolders()
      ..sort((a, b) => a.position.compareTo(b.position));
    _folders
      ..clear()
      ..addAll(storedFolders);
    _isInitialized = true;
    await _migrateNfcTagModes();
    notifyListeners();
  }

  /// Global "pause when tag is removed" setting from before tag modes were
  /// configured per folder (up to 1.3.x).
  static const String legacyPauseOnTagRemovalKey = 'pause_on_tag_removal';

  /// Gives every folder without a tag mode (data or backup from an older app
  /// version) one derived from the old per-folder "next track on rescan" flag
  /// and the old global "pause when tag is removed" setting, then drops the
  /// global setting.
  Future<void> _migrateNfcTagModes() async {
    try {
      final legacyPause =
          _storageService.getSetting(
            legacyPauseOnTagRemovalKey,
            defaultValue: false,
          ) ==
          true;
      for (int i = 0; i < _folders.length; i++) {
        final folder = _folders[i];
        if (folder.nfcTagMode != null) continue;
        final mode = folder.nfcSkipsToNext
            ? NfcTagMode.nextTrack
            : legacyPause
            ? NfcTagMode.playWhilePresent
            : NfcTagMode.togglePlayPause;
        final migrated = folder.copyWith(nfcTagMode: mode);
        await _storageService.saveFolder(migrated);
        _folders[i] = migrated;
        debugPrint('🔀 Migrated tag mode of "${folder.name}" to ${mode.name}');
      }
      await _storageService.deleteSetting(legacyPauseOnTagRemovalKey);
    } catch (e) {
      // Keep the legacy setting so the migration is retried on next start.
      debugPrint('⚠️ Failed to migrate NFC tag modes: $e');
    }
  }

  /// Called when premium status changes
  void _onPremiumChanged() {
    notifyListeners();
  }

  void addFolder(Folder folder) {
    // Safeguard check (UI should handle this for instant feedback)
    if (isFolderLimitReached()) {
      return;
    }

    // Set position to the end of the list
    final newFolder = folder.copyWith(
      position: _folders.length,
      nfcTagMode: folder.tagMode,
    );

    _folders.add(newFolder);
    _saveFolderToStorage(newFolder);
    notifyListeners();
  }

  /// Remove a folder and all its child subfolders from storage.
  /// Returns the IDs of all removed folders (including children) so the caller
  /// can clean up songs and NFC mappings.
  Future<List<String>> removeFolder(String folderId) async {
    final removedIds = <String>[];

    // Remove children first (subfolders of this folder)
    final children = getChildFolders(folderId);
    for (final child in children) {
      final childIndex = _folders.indexWhere((f) => f.id == child.id);
      if (childIndex != -1) {
        _folders.removeAt(childIndex);
        await _deleteFolderFromStorage(child.id);
        removedIds.add(child.id);
      }
    }

    // Remove the folder itself
    final index = _folders.indexWhere((f) => f.id == folderId);
    if (index != -1) {
      _folders.removeAt(index);
      await _deleteFolderFromStorage(folderId);
      removedIds.add(folderId);
    }

    // Update positions of remaining root folders
    await _updateFolderPositions();

    notifyListeners();
    return removedIds;
  }

  /// Add a subfolder inside a parent (group) folder.
  void addSubFolder(String parentFolderId, Folder subfolder) {
    if (isFolderLimitReached()) return;

    // Position = number of existing children
    final childCount = getChildFolders(parentFolderId).length;
    // Preserve all properties from the passed subfolder (especially songIds,
    // NFC UUID, shuffle/loop settings) — only override position and parent.
    final newSubfolder = Folder(
      id: subfolder.id,
      name: subfolder.name,
      songIds: List<String>.from(subfolder.songIds),
      isExpanded: subfolder.isExpanded,
      position: childCount,
      parentFolderId: parentFolderId,
      connectedNfcUuid: subfolder.connectedNfcUuid,
      isShuffleEnabled: subfolder.isShuffleEnabled,
      isLoopPlaylistEnabled: subfolder.isLoopPlaylistEnabled,
      nfcSkipsToNext: subfolder.nfcSkipsToNext,
      nfcTagMode: subfolder.tagMode,
      lastPlayedSongIndex: subfolder.lastPlayedSongIndex,
      lastPlayedPositionMs: subfolder.lastPlayedPositionMs,
    );
    _folders.add(newSubfolder);
    _saveFolderToStorage(newSubfolder);
    notifyListeners();
  }

  /// Reorder subfolders within a group
  Future<void> reorderSubFolders(
    String parentId,
    int oldIndex,
    int newIndex,
  ) async {
    if (oldIndex < newIndex) newIndex -= 1;

    // Work on only the children of this parent
    final children = getChildFolders(parentId);
    final moved = children.removeAt(oldIndex);
    children.insert(newIndex, moved);

    // Update positions for those children
    for (int i = 0; i < children.length; i++) {
      final idx = _folders.indexWhere((f) => f.id == children[i].id);
      if (idx != -1) {
        _folders[idx] = _folders[idx].copyWith(position: i);
        await _saveFolderToStorage(_folders[idx]);
      }
    }
    notifyListeners();
  }

  void updateFolder(Folder updatedFolder) {
    final folderIndex = _folders.indexWhere(
      (folder) => folder.id == updatedFolder.id,
    );
    if (folderIndex != -1) {
      final updated = updatedFolder.copyWith(
        position: _folders[folderIndex].position,
      );
      _folders[folderIndex] = updated;
      _saveFolderToStorage(updated);
      notifyListeners();
    }
  }

  void addSongToFolder(String folderId, String songId) {
    final folderIndex = _folders.indexWhere((folder) => folder.id == folderId);
    if (folderIndex != -1) {
      // Safeguard check (UI should handle this for instant feedback)
      if (isSongLimitReached(folderId)) {
        return;
      }

      final updatedFolder = _folders[folderIndex].copyWith(
        songIds: [..._folders[folderIndex].songIds, songId],
      );
      _folders[folderIndex] = updatedFolder;
      _saveFolderToStorage(updatedFolder);
      notifyListeners();
    }
  }

  void removeSongFromFolder(String folderId, String songId) {
    final folderIndex = _folders.indexWhere((folder) => folder.id == folderId);
    if (folderIndex != -1) {
      final updatedFolder = _folders[folderIndex].copyWith(
        songIds: _folders[folderIndex].songIds
            .where((id) => id != songId)
            .toList(),
      );
      _folders[folderIndex] = updatedFolder;
      _saveFolderToStorage(updatedFolder);
      notifyListeners();
    }
  }

  void toggleFolderExpansion(String folderId) {
    final folderIndex = _folders.indexWhere((folder) => folder.id == folderId);
    if (folderIndex != -1) {
      final updatedFolder = _folders[folderIndex].copyWith(
        isExpanded: !_folders[folderIndex].isExpanded,
      );
      _folders[folderIndex] = updatedFolder;

      _saveFolderToStorage(updatedFolder);

      notifyListeners();
    }
  }

  // ========== STORAGE OPERATIONS ==========

  /// Save a folder to storage (with fallback to in-memory on error)
  Future<void> _saveFolderToStorage(Folder folder) async {
    if (!_isInitialized) return; // Skip if not initialized yet

    try {
      await _storageService.saveFolder(folder);
    } catch (e) {
      debugPrint('⚠️ Failed to save folder to storage: $e');
      // Continue without storage - data will be lost on app restart
    }
  }

  /// Update positions of root-level folders after reordering or removal.
  /// Child folder positions are managed separately within their parent.
  Future<void> _updateFolderPositions() async {
    final roots = rootFolders;
    for (int i = 0; i < roots.length; i++) {
      final idx = _folders.indexWhere((f) => f.id == roots[i].id);
      if (idx != -1) {
        _folders[idx] = _folders[idx].copyWith(position: i);
        await _saveFolderToStorage(_folders[idx]);
      }
    }
  }

  /// Delete a folder from storage (with fallback to in-memory on error)
  Future<void> _deleteFolderFromStorage(String folderId) async {
    if (!_isInitialized) return; // Skip if not initialized yet

    try {
      await _storageService.deleteFolder(folderId);
    } catch (e) {
      debugPrint('⚠️ Failed to delete folder from storage: $e');
      // Continue without storage
    }
  }

  /// Clear all folders from storage
  Future<void> clearAllFolders() async {
    try {
      await _storageService.clearFolders();
      _folders.clear();
      debugPrint('🧹 Cleared all folders from storage');
    } catch (e) {
      debugPrint('❌ Failed to clear folders from storage: $e');
    }
  }

  /// Reorder root-level folders and update their positions.
  /// Indices refer to positions within the root folders list.
  Future<void> reorderFolders(int oldIndex, int newIndex) async {
    if (oldIndex < newIndex) newIndex -= 1;

    final roots = rootFolders;
    if (oldIndex >= roots.length || newIndex >= roots.length) return;

    // Find global indices for the two root folders
    final movedId = roots[oldIndex].id;
    final movedGlobalIdx = _folders.indexWhere((f) => f.id == movedId);
    if (movedGlobalIdx == -1) return;

    final folder = _folders.removeAt(movedGlobalIdx);

    // Recalculate insertion point in global list based on new root position
    final targetId = roots[newIndex].id;
    final targetGlobalIdx = _folders.indexWhere((f) => f.id == targetId);
    final insertAt = targetGlobalIdx == -1
        ? _folders.length
        : (oldIndex < newIndex ? targetGlobalIdx + 1 : targetGlobalIdx);
    _folders.insert(insertAt, folder);

    // Update positions
    await _updateFolderPositions();

    notifyListeners();
  }

  /// Get storage statistics
  Map<String, dynamic> getStorageStats() {
    return _storageService.getStorageStats();
  }

  // ========== FOLDER NFC & PLAYLIST OPERATIONS ==========

  void connectFolderToNfc(String folderId, String nfcUuid) {
    final folderIndex = _folders.indexWhere((f) => f.id == folderId);
    if (folderIndex != -1) {
      final updated = _folders[folderIndex].copyWith(
        connectedNfcUuid: () => nfcUuid,
      );
      _folders[folderIndex] = updated;
      _saveFolderToStorage(updated);
      notifyListeners();
    }
  }

  void disconnectFolderFromNfc(String folderId) {
    final folderIndex = _folders.indexWhere((f) => f.id == folderId);
    if (folderIndex != -1) {
      final updated = _folders[folderIndex].copyWith(
        connectedNfcUuid: () => null,
      );
      _folders[folderIndex] = updated;
      _saveFolderToStorage(updated);
      notifyListeners();
    }
  }

  void updateFolderPlaybackState(
    String folderId, {
    int? lastPlayedSongIndex,
    int? lastPlayedPositionMs,
  }) {
    final folderIndex = _folders.indexWhere((f) => f.id == folderId);
    if (folderIndex != -1) {
      final updated = _folders[folderIndex].copyWith(
        lastPlayedSongIndex: () => lastPlayedSongIndex,
        lastPlayedPositionMs: () => lastPlayedPositionMs,
      );
      _folders[folderIndex] = updated;
      _saveFolderToStorage(updated);
      // Don't notify listeners to avoid UI flicker during playback
    }
  }

  void updateFolderShuffle(String folderId, bool value) {
    final folderIndex = _folders.indexWhere((f) => f.id == folderId);
    if (folderIndex != -1) {
      final updated = _folders[folderIndex].copyWith(isShuffleEnabled: value);
      _folders[folderIndex] = updated;
      _saveFolderToStorage(updated);
      notifyListeners();
    }
  }

  void updateFolderLoop(String folderId, bool value) {
    final folderIndex = _folders.indexWhere((f) => f.id == folderId);
    if (folderIndex != -1) {
      final updated = _folders[folderIndex].copyWith(
        isLoopPlaylistEnabled: value,
      );
      _folders[folderIndex] = updated;
      _saveFolderToStorage(updated);
      notifyListeners();
    }
  }

  void updateFolderNfcTagMode(String folderId, NfcTagMode mode) {
    final folderIndex = _folders.indexWhere((f) => f.id == folderId);
    if (folderIndex != -1) {
      final updated = _folders[folderIndex].copyWith(
        nfcTagMode: mode,
        nfcSkipsToNext: mode == NfcTagMode.nextTrack,
      );
      _folders[folderIndex] = updated;
      _saveFolderToStorage(updated);
      notifyListeners();
    }
  }

  Folder? findFolderByNfcUuid(String nfcUuid) {
    return _folders.firstWhereOrNull((f) => f.connectedNfcUuid == nfcUuid);
  }

  // ========== SONG MOVE & COPY OPERATIONS ==========

  /// Check for conflicts when moving/copying a song to a target folder
  /// Returns MoveResult with conflict info if any issues found, null if all clear
  MoveResult? _checkMoveConflicts(
    String songId,
    String toFolderId,
    List<dynamic> songs,
  ) {
    // Check if target folder has song limit
    if (isSongLimitReached(toFolderId)) {
      return MoveResult(success: false, reason: MoveFailureReason.songLimit);
    }

    // Check if song already exists in target folder
    final toFolderIndex = _folders.indexWhere((f) => f.id == toFolderId);
    if (toFolderIndex != -1) {
      final toFolder = _folders[toFolderIndex];
      if (toFolder.songIds.contains(songId)) {
        return MoveResult(success: false, reason: MoveFailureReason.duplicate);
      }
    }

    // Check for NFC conflict
    final song = songs.firstWhereOrNull((s) => s.id == songId);
    if (song != null && song.connectedNfcUuid != null) {
      if (toFolderIndex != -1) {
        final toFolder = _folders[toFolderIndex];
        final conflictingSongId = toFolder.songIds.firstWhereOrNull((id) {
          final folderSong = songs.firstWhereOrNull((s) => s.id == id);
          return folderSong != null &&
              folderSong.connectedNfcUuid == song.connectedNfcUuid;
        });

        if (conflictingSongId != null) {
          return MoveResult(
            success: false,
            reason: MoveFailureReason.nfcConflict,
            conflictingSongId: conflictingSongId,
          );
        }
      }
    }

    return null; // No conflicts
  }

  /// Move a song from one folder to another
  /// Returns MoveResult with success status and optional conflict info
  Future<MoveResult> moveSongToFolder(
    String songId,
    String fromFolderId,
    String toFolderId,
    List<dynamic> songs,
  ) async {
    // Check for conflicts
    final conflict = _checkMoveConflicts(songId, toFolderId, songs);
    if (conflict != null) return conflict;

    // Remove from source folder
    removeSongFromFolder(fromFolderId, songId);

    // Add to target folder
    addSongToFolder(toFolderId, songId);

    return MoveResult(success: true);
  }

  /// Copy a song to another folder as an independent song with its own id
  /// and its own copy of the audio file. With [withNfc] false the copy is not
  /// connected to the original's NFC tag (the original keeps it).
  /// Returns MoveResult with success status and optional conflict info; on
  /// success [MoveResult.copiedSongId] is the id of the new song.
  Future<MoveResult> copySongToFolder(
    String songId,
    String toFolderId,
    SongProvider songProvider, {
    bool withNfc = true,
    bool checkNfcConflict = true,
  }) async {
    final songs = songProvider.songs;
    final song = songs.firstWhereOrNull((s) => s.id == songId);
    if (song == null) {
      return MoveResult(success: false, reason: MoveFailureReason.notFound);
    }

    final conflict = _checkMoveConflicts(songId, toFolderId, songs);
    if (conflict != null &&
        (checkNfcConflict ||
            conflict.reason != MoveFailureReason.nfcConflict)) {
      return conflict;
    }

    final copy = await _duplicateSong(song, withNfc: withNfc);
    if (isSongLimitReached(toFolderId)) {
      await SongFiles.deleteIfUnused(copy.filePath, copy.id, songs);
      return MoveResult(success: false, reason: MoveFailureReason.songLimit);
    }
    songProvider.addSong(copy);
    addSongToFolder(toFolderId, copy.id);

    return MoveResult(success: true, copiedSongId: copy.id);
  }

  Future<Song> _duplicateSong(
    Song song, {
    bool withNfc = true,
    bool keepPosition = false,
  }) async => Song(
    id: const Uuid().v4(),
    title: song.title,
    filePath: await SongFiles.duplicate(song.filePath),
    connectedNfcUuid: withNfc ? song.connectedNfcUuid : null,
    isLoopEnabled: song.isLoopEnabled,
    rememberPosition: song.rememberPosition,
    savedPositionMs: keepPosition ? song.savedPositionMs : null,
  );

  /// Older versions "copied" a song by adding the same song id to another
  /// folder, so deleting it in one folder removed it everywhere. Splits every
  /// song that is listed in more than one folder (or twice in one folder)
  /// into independent songs with their own audio file.
  /// Returns the ids of the new songs.
  Future<List<String>> separateSharedSongs(SongProvider songProvider) async {
    final created = <String>[];
    // Song id -> folder that keeps the original song
    final keptIn = <String, String>{};
    for (final folderId in _folders.map((f) => f.id).toList()) {
      var j = 0;
      while (true) {
        final folder = _folders.firstWhereOrNull((f) => f.id == folderId);
        if (folder == null || j >= folder.songIds.length) break;
        final songId = folder.songIds[j++];
        if (keptIn.putIfAbsent(songId, () => folderId) == folderId &&
            folder.songIds.indexOf(songId) == j - 1) {
          continue;
        }
        final song = songProvider.songs.firstWhereOrNull((s) => s.id == songId);
        if (song == null) continue;

        // A tag may only be connected to one song per folder
        final copy = await _duplicateSong(
          song,
          withNfc: keptIn[songId] != folderId,
          keepPosition: true,
        );
        // The folder may have changed while the file was copied
        final index = _folders.indexWhere((f) => f.id == folderId);
        final current = index == -1 ? null : _folders[index];
        var pos = current?.songIds.indexOf(songId) ?? -1;
        if (pos != -1 && keptIn[songId] == folderId) {
          pos = current!.songIds.indexOf(songId, pos + 1);
        }
        if (current == null || pos == -1) {
          await SongFiles.deleteIfUnused(
            copy.filePath,
            copy.id,
            songProvider.songs,
          );
          continue;
        }
        await _storageService.saveSong(copy);
        songProvider.addSong(copy);
        final ids = current.songIds.toList()..[pos] = copy.id;
        final updated = current.copyWith(songIds: ids);
        _folders[index] = updated;
        // Saved per copy, so an interrupted run leaves no orphan songs
        await _saveFolderToStorage(updated);
        created.add(copy.id);
        j = pos + 1;
        debugPrint(
          '🧬 Separated shared song "${song.title}" in folder ${folder.name}',
        );
      }
    }
    if (created.isNotEmpty) notifyListeners();
    return created;
  }
}

/// Enum for move/copy failure reasons
enum MoveFailureReason { songLimit, nfcConflict, duplicate, notFound }

/// Result class for move/copy operations
class MoveResult {
  final bool success;
  final MoveFailureReason? reason;
  final String? conflictingSongId;
  final String? copiedSongId;

  MoveResult({
    required this.success,
    this.reason,
    this.conflictingSongId,
    this.copiedSongId,
  });
}
