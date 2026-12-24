import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import 'song.dart';

/// Helpers that keep every song's audio file independent of other songs.
abstract final class SongFiles {
  static bool _isLocal(String path) =>
      path.isNotEmpty && !path.startsWith('content://');

  /// Copies the audio file at [path] next to the original under a unique
  /// name. Returns the original path if it cannot be copied (e.g. a
  /// content:// URI or a missing file).
  static Future<String> duplicate(String path) async {
    if (!_isLocal(path)) return path;
    try {
      final source = File(path);
      if (!await source.exists()) return path;
      final base = p.basenameWithoutExtension(path);
      final ext = p.extension(path);
      final suffix = const Uuid().v4().substring(0, 8);
      final target = p.join(p.dirname(path), '${base}_$suffix$ext');
      await source.copy(target);
      return target;
    } catch (e) {
      debugPrint('⚠️ Failed to copy audio file $path: $e');
      return path;
    }
  }

  /// Deletes the audio file at [path] unless another song in [songs]
  /// (other than [songId]) still uses it.
  static Future<void> deleteIfUnused(
    String path,
    String songId,
    Iterable<Song> songs,
  ) async {
    if (!_isLocal(path)) return;
    if (songs.any((s) => s.id != songId && s.filePath == path)) {
      debugPrint('ℹ️ Audio file still used by another song, keeping: $path');
      return;
    }
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
        debugPrint('🗑️ Deleted audio file: $path');
      }
    } catch (e) {
      debugPrint('⚠️ Failed to delete audio file: $e');
    }
  }
}
