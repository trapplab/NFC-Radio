import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../config/settings_provider.dart';
import '../config/theme_provider.dart';
import '../nfc/nfc_music_mapping.dart';
import '../nfc/nfc_service.dart';
import '../storage/folder.dart';
import '../storage/song.dart';

/// Returns a function that reloads all data providers from storage, e.g.
/// after a backup or share was imported. The providers are looked up now,
/// so the function can be called after [context] is gone.
Future<void> Function() dataReloader(BuildContext context) {
  final songProvider = Provider.of<SongProvider>(context, listen: false);
  final folderProvider = Provider.of<FolderProvider>(context, listen: false);
  final mappingProvider = Provider.of<NFCMusicMappingProvider>(
    context,
    listen: false,
  );
  final settingsProvider = Provider.of<SettingsProvider>(
    context,
    listen: false,
  );
  final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
  final nfcService = Provider.of<NFCService>(context, listen: false);
  return () async {
    await Future.wait([
      songProvider.reload(),
      folderProvider.reload(),
      mappingProvider.reload(),
      settingsProvider.reload(),
      themeProvider.reload(),
    ]);
    mappingProvider.syncWithSongs(songProvider.songs);
    nfcService.stopTagPresenceMonitoring();
    final separated = await folderProvider.separateSharedSongs(songProvider);
    if (separated.isNotEmpty) {
      mappingProvider.syncWithSongs(songProvider.songs);
    }
  };
}
