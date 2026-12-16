import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:nfc_radio/nfc/nfc_music_mapping.dart';
import 'package:nfc_radio/services/backup_service.dart';
import 'package:nfc_radio/storage/folder.dart';
import 'package:nfc_radio/storage/song.dart';
import 'package:nfc_radio/storage/storage_service.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory rootDir;
  late Directory supportDir;
  late Directory docsDir;
  late Directory tempDir;
  late Directory downloadsDir;

  setUpAll(() async {
    rootDir = await Directory.systemTemp.createTemp('backup_test_');
    supportDir = await Directory(p.join(rootDir.path, 'support')).create();
    docsDir = await Directory(p.join(rootDir.path, 'docs')).create();
    tempDir = await Directory(p.join(rootDir.path, 'tmp')).create();
    downloadsDir = await Directory(p.join(rootDir.path, 'downloads')).create();

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async {
            switch (call.method) {
              case 'getApplicationSupportDirectory':
                return supportDir.path;
              case 'getApplicationDocumentsDirectory':
                return docsDir.path;
              case 'getTemporaryDirectory':
                return tempDir.path;
              case 'getDownloadsDirectory':
                return downloadsDir.path;
            }
            return null;
          },
        );

    await StorageService.instance.initialize();
  });

  tearDownAll(() async {
    await Hive.close();
    await rootDir.delete(recursive: true);
  });

  test(
    'exports and restores songs, folders, mappings, settings and audio',
    () async {
      final storage = StorageService.instance;
      final audioFile = File(p.join(supportDir.path, 'audio', 'song.mp3'));
      await audioFile.create(recursive: true);
      await audioFile.writeAsBytes(List<int>.generate(4096, (i) => i % 256));

      await storage.saveSong(
        Song(
          id: 's1',
          title: 'Gruffalo',
          filePath: audioFile.path,
          connectedNfcUuid: 'aa:bb',
          rememberPosition: true,
          savedPositionMs: 1234,
        ),
      );
      await storage.saveFolder(Folder(id: 'f1', name: 'Kids', songIds: ['s1']));
      await storage.saveMapping(
        NFCMusicMapping(nfcUuid: 'aa:bb', songId: 's1'),
      );
      await storage.saveSetting('pause_on_tag_removal', true);
      await storage.saveSetting('theme_color', 0xFF000000);

      final zipPath = await BackupService.instance.createBackupFile(
        appVersion: '1.2.0',
      );
      final savedPath = await BackupService.instance.saveBackupFile(zipPath);
      expect(savedPath, isNotNull);
      expect(File(zipPath).existsSync(), isFalse);

      final archive = ZipDecoder().decodeBytes(
        File(savedPath!).readAsBytesSync(),
      );
      expect(archive.findFile('backup.json'), isNotNull);
      expect(archive.findFile('audio/s1/song.mp3'), isNotNull);

      await storage.clearAllData();
      final otherFile = File(p.join(supportDir.path, 'audio', 'other.mp3'));
      await otherFile.writeAsBytes([1, 2, 3]);
      await storage.saveSong(
        Song(id: 's2', title: 'Other', filePath: otherFile.path),
      );
      await storage.saveSetting('filter_audio_only', false);

      await BackupService.instance.restoreBackup(savedPath);

      final songs = storage.getAllSongs();
      expect(songs.map((s) => s.id), ['s1']);
      final restored = songs.single;
      expect(restored.title, 'Gruffalo');
      expect(restored.connectedNfcUuid, 'aa:bb');
      expect(restored.savedPositionMs, 1234);
      expect(
        p.isWithin(
          Platform.isLinux ? supportDir.path : docsDir.path,
          restored.filePath,
        ),
        isTrue,
      );
      expect(restored.filePath, isNot(audioFile.path));
      expect(
        File(restored.filePath).readAsBytesSync(),
        audioFile.readAsBytesSync(),
      );

      expect(storage.getAllFolders().single.songIds, ['s1']);
      expect(storage.getAllMappings().single.nfcUuid, 'aa:bb');
      expect(storage.getSetting('pause_on_tag_removal'), isTrue);
      expect(storage.getSetting('theme_color'), 0xFF000000);
      expect(storage.getSetting('filter_audio_only'), isNull);
      expect(otherFile.existsSync(), isFalse);
    },
  );

  test('ignores untrusted file paths and invalid settings', () async {
    final storage = StorageService.instance;
    final zipPath = p.join(tempDir.path, 'crafted.zip');
    final archive = Archive()
      ..addFile(
        ArchiveFile.string(
          'backup.json',
          jsonEncode({
            'format': 'nfc_radio_backup',
            'formatVersion': 1,
            'songs': [
              {
                'id': 's9',
                'title': 'Crafted',
                'filePath': p.join(supportDir.path, 'songs.hive'),
                'archivePath': null,
              },
            ],
            'folders': [],
            'mappings': [],
            'settings': {
              'sleep_timer_duration_minutes': '30',
              'auto_sleep_timer_start_hour': 99,
              'pause_on_tag_removal': true,
              'unknown_key': 1,
            },
            'tutorial': {
              'onboarding_shown': 'yes',
              'settings_tutorial_shown': true,
            },
          }),
        ),
      );
    File(zipPath).writeAsBytesSync(ZipEncoder().encode(archive));

    await BackupService.instance.restoreBackup(zipPath);

    expect(storage.getAllSongs().single.filePath, isEmpty);
    expect(storage.getAllSettings(), {'pause_on_tag_removal': true});
    final tutorial = await Hive.openBox<dynamic>('tutorial');
    expect(tutorial.toMap(), {'settings_tutorial_shown': true});
  });

  test('rejects files that are not NFC Radio backups', () async {
    final bogus = File(p.join(tempDir.path, 'bogus.zip'));
    await bogus.writeAsString('not a zip');
    await expectLater(
      BackupService.instance.restoreBackup(bogus.path),
      throwsA(isA<InvalidBackupException>()),
    );
  });
}
