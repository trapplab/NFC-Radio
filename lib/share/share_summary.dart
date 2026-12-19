import 'dart:math';

/// A folder inside a share. [parent] is the index of the parent folder in
/// [ShareSummary.folders], or -1 for a top-level folder of the share.
class ShareFolderInfo {
  final String name;

  /// Songs of the folder in order, as indexes into the share's songs
  /// (0 to [ShareSummary.songCount] - 1). A song can be in several folders.
  final List<int> songs;
  final int parent;
  final bool hasTag;

  const ShareFolderInfo({
    required this.name,
    required this.songs,
    this.parent = -1,
    this.hasTag = false,
  });

  int get songCount => songs.length;

  bool get isRoot => parent < 0;

  Map<String, dynamic> toJson() => {
    'name': name,
    'songs': songs,
    'parent': parent,
    'hasTag': hasTag,
  };

  factory ShareFolderInfo.fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    final songs = json['songs'];
    final parent = json['parent'] ?? -1;
    if (name is! String ||
        songs is! List ||
        songs.length > ShareSummary.maxSongs ||
        songs.any((i) => i is! int || i < 0) ||
        parent is! int) {
      throw const FormatException('Invalid folder info');
    }
    return ShareFolderInfo(
      name: name.length > 200 ? name.substring(0, 200) : name,
      songs: List<int>.from(songs),
      parent: parent,
      hasTag: json['hasTag'] == true,
    );
  }
}

/// What a free user would not receive because of the limits.
class ImportPreview {
  final int skippedFolders;
  final int skippedSongs;

  /// [skippedSongs] is a maximum: when merging, songs the target folder
  /// already contains are skipped as duplicates instead, which is only known
  /// after the transfer.
  final bool atMost;

  const ImportPreview({
    this.skippedFolders = 0,
    this.skippedSongs = 0,
    this.atMost = false,
  });

  bool get isCut => skippedFolders > 0 || skippedSongs > 0;
}

/// Describes the content of a share; sent with the offer so the receiver can
/// decide before anything is transferred.
class ShareSummary {
  static const int maxFolders = 1000;
  static const int maxSongs = 10000;

  /// All folders in import order: each top-level folder followed by its
  /// subfolders.
  final List<ShareFolderInfo> folders;
  final int songCount;
  final int tagCount;
  final int totalBytes;

  const ShareSummary({
    required this.folders,
    required this.songCount,
    required this.tagCount,
    required this.totalBytes,
  });

  List<ShareFolderInfo> get rootFolders =>
      folders.where((f) => f.isRoot).toList();

  /// A share of exactly one folder without subfolders can be added to an
  /// existing folder of the receiver.
  bool get mergeable => folders.length == 1;

  /// Mirrors the limit handling of the backup import (`_applyLimits` and
  /// `_planMerge` in BackupService): songs are counted once, even if they
  /// are in several folders.
  ImportPreview preview({
    required int maxFolders,
    required int maxSongsPerFolder,
    required int existingFolderCount,
    int? mergeTargetSongCount,
  }) {
    if (mergeTargetSongCount != null) {
      final unique = {for (final f in folders) ...f.songs}.length;
      final allowed = max(0, maxSongsPerFolder - mergeTargetSongCount);
      return ImportPreview(
        skippedSongs: max(0, unique - allowed),
        atMost: true,
      );
    }
    final remaining = max(0, maxFolders - existingFolderCount);
    final kept = folders.take(remaining).toList();
    final keptSongs = {
      for (final f in kept) ...f.songs.take(maxSongsPerFolder),
    };
    return ImportPreview(
      skippedFolders: folders.length - kept.length,
      skippedSongs: max(0, songCount - keptSongs.length),
    );
  }

  Map<String, dynamic> toJson() => {
    'folders': folders.map((f) => f.toJson()).toList(),
    'songCount': songCount,
    'tagCount': tagCount,
    'totalBytes': totalBytes,
  };

  factory ShareSummary.fromJson(Map<String, dynamic> json) {
    final rawFolders = json['folders'];
    final songCount = json['songCount'];
    final tagCount = json['tagCount'];
    final totalBytes = json['totalBytes'];
    if (rawFolders is! List ||
        rawFolders.length > maxFolders ||
        songCount is! int ||
        tagCount is! int ||
        totalBytes is! int ||
        songCount < 0 ||
        songCount > maxSongs ||
        tagCount < 0 ||
        totalBytes < 0) {
      throw const FormatException('Invalid share summary');
    }
    final folders = [
      for (final raw in rawFolders)
        ShareFolderInfo.fromJson(Map<String, dynamic>.from(raw as Map)),
    ];
    var songRefs = 0;
    for (var i = 0; i < folders.length; i++) {
      if (folders[i].parent >= i) {
        throw const FormatException('Invalid folder order');
      }
      songRefs += folders[i].songs.length;
      if (songRefs > maxSongs * 4 ||
          folders[i].songs.any((index) => index >= songCount)) {
        throw const FormatException('Invalid song index');
      }
    }
    return ShareSummary(
      folders: folders,
      songCount: songCount,
      tagCount: tagCount,
      totalBytes: totalBytes,
    );
  }
}
