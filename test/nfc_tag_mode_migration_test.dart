import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:nfc_radio/config/config.dart';
import 'package:nfc_radio/services/backup_service.dart';
import 'package:nfc_radio/storage/folder.dart';
import 'package:nfc_radio/storage/storage_service.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory rootDir;
  final storage = StorageService.instance;
  const legacyKey = FolderProvider.legacyPauseOnTagRemovalKey;

  setUpAll(() async {
    // The migration does not depend on the flavor; avoid the Play IAP plugin.
    AppConfig.flavorOverride = 'fdroid';
    rootDir = await Directory.systemTemp.createTemp('tag_mode_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => rootDir.path,
        );
    await storage.initialize();
  });

  setUp(() async {
    await storage.clearAllData();
  });

  tearDownAll(() async {
    AppConfig.flavorOverride = null;
    await Hive.close();
    await rootDir.delete(recursive: true);
  });

  Future<Map<String, NfcTagMode?>> storedModes() async => {
    for (final f in storage.getAllFolders()) f.id: f.nfcTagMode,
  };

  test('migrates legacy flags with global pause-on-removal enabled', () async {
    await storage.saveFolder(Folder(id: 'plain', name: 'Plain'));
    await storage.saveFolder(
      Folder(id: 'skip', name: 'Skip', nfcSkipsToNext: true),
    );
    await storage.saveFolder(
      Folder(id: 'set', name: 'Set', nfcTagMode: NfcTagMode.togglePlayPause),
    );
    await storage.saveSetting(legacyKey, true);

    await FolderProvider().initialize();

    expect(await storedModes(), {
      'plain': NfcTagMode.playWhilePresent,
      'skip': NfcTagMode.nextTrack,
      'set': NfcTagMode.togglePlayPause,
    });
    expect(storage.getSetting(legacyKey), isNull);
  });

  test('migrates legacy flags without global setting', () async {
    await storage.saveFolder(Folder(id: 'plain', name: 'Plain'));
    await storage.saveFolder(
      Folder(id: 'skip', name: 'Skip', nfcSkipsToNext: true),
    );

    await FolderProvider().initialize();

    expect(await storedModes(), {
      'plain': NfcTagMode.togglePlayPause,
      'skip': NfcTagMode.nextTrack,
    });
  });

  test('migrates folders of a restored old backup', () async {
    final provider = FolderProvider();
    await provider.initialize();

    final zipPath = p.join(rootDir.path, 'old_backup.zip');
    final archive = Archive()
      ..addFile(
        ArchiveFile.string(
          'backup.json',
          jsonEncode({
            'format': 'nfc_radio_backup',
            'formatVersion': 1,
            'songs': [],
            'folders': [
              {'id': 'a', 'name': 'A', 'nfcSkipsToNext': false},
              {'id': 'b', 'name': 'B', 'nfcSkipsToNext': true},
            ],
            'mappings': [],
            'settings': {'pause_on_tag_removal': true},
          }),
        ),
      );
    File(zipPath).writeAsBytesSync(ZipEncoder().encode(archive));

    await BackupService.instance.importBackup(zipPath);
    await provider.reload();

    expect(await storedModes(), {
      'a': NfcTagMode.playWhilePresent,
      'b': NfcTagMode.nextTrack,
    });
    expect(
      {for (final f in provider.folders) f.id: f.tagMode},
      {'a': NfcTagMode.playWhilePresent, 'b': NfcTagMode.nextTrack},
    );
    expect(storage.getSetting(legacyKey), isNull);
  });

  test('keeps tag modes through a backup round trip', () async {
    await storage.saveFolder(
      Folder(id: 'a', name: 'A', nfcTagMode: NfcTagMode.playWhilePresent),
    );
    final provider = FolderProvider();
    await provider.initialize();

    final zipPath = await BackupService.instance.createBackupFile();
    await storage.clearAllData();
    await BackupService.instance.importBackup(zipPath);
    await provider.reload();

    expect(await storedModes(), {'a': NfcTagMode.playWhilePresent});
  });
}
