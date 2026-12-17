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

  setUp(() async {
    await StorageService.instance.clearAllData();
  });

  test(
    'exports and imports songs, folders, mappings, settings and audio',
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

      await BackupService.instance.importBackup(savedPath);

      final songs = storage.getAllSongs();
      expect(songs.map((s) => s.id).toSet(), {'s1', 's2'});
      final restored = songs.firstWhere((s) => s.id == 's1');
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
      // Existing data and settings are kept
      expect(storage.getSetting('filter_audio_only'), isFalse);
      expect(otherFile.existsSync(), isTrue);
    },
  );

  test(
    'keeps existing data, gives clashing IDs new ones and unlinks used tags',
    () async {
      final storage = StorageService.instance;
      await storage.saveSong(
        Song(id: 's1', title: 'Gruffalo', filePath: '', connectedNfcUuid: 'aa'),
      );
      await storage.saveSong(
        Song(id: 's2', title: 'Free', filePath: '', connectedNfcUuid: 'bb'),
      );
      await storage.saveFolder(
        Folder(
          id: 'f1',
          name: 'Kids',
          songIds: ['s1', 's2'],
          connectedNfcUuid: 'ff',
        ),
      );
      await storage.saveMapping(NFCMusicMapping(nfcUuid: 'aa', songId: 's1'));
      await storage.saveMapping(NFCMusicMapping(nfcUuid: 'bb', songId: 's2'));
      await storage.saveSetting('theme_color', 1);

      final zipPath = await BackupService.instance.createBackupFile();

      // Tag 'bb' becomes free again before the import
      final s2 = storage.getSong('s2')!..connectedNfcUuid = null;
      await storage.saveSong(s2);
      await storage.deleteMapping('s2');
      await storage.saveSetting('theme_color', 2);

      final result = await BackupService.instance.importBackup(zipPath);
      expect(result.folders, 1);
      expect(result.songs, 2);
      expect(result.unlinkedTags, 2);

      final folders = storage.getAllFolders();
      expect(folders, hasLength(2));
      final original = folders.firstWhere((f) => f.id == 'f1');
      final imported = folders.firstWhere((f) => f.id != 'f1');
      expect(original.songIds, ['s1', 's2']);
      expect(original.connectedNfcUuid, 'ff');
      expect(imported.connectedNfcUuid, isNull);
      expect(imported.position, 1);
      expect(imported.songIds, hasLength(2));
      expect(imported.songIds.toSet().intersection({'s1', 's2'}), isEmpty);

      final songs = {for (final s in storage.getAllSongs()) s.id: s};
      expect(songs, hasLength(4));
      expect(songs['s1']!.connectedNfcUuid, 'aa');
      final importedSongs = imported.songIds.map((id) => songs[id]!).toList();
      final importedGruffalo = importedSongs.firstWhere(
        (s) => s.title == 'Gruffalo',
      );
      final importedFree = importedSongs.firstWhere((s) => s.title == 'Free');
      expect(importedGruffalo.connectedNfcUuid, isNull);
      expect(importedFree.connectedNfcUuid, 'bb');

      final mappings = {
        for (final m in storage.getAllMappings()) m.songId: m.nfcUuid,
      };
      expect(mappings, {'s1': 'aa', importedFree.id: 'bb'});
      expect(storage.getSetting('theme_color'), 2);
    },
  );

  test('does not exceed import limits', () async {
    final storage = StorageService.instance;
    final songIds = [for (var i = 0; i < 8; i++) 's$i'];
    for (final id in songIds) {
      await storage.saveSong(Song(id: id, title: id, filePath: ''));
    }
    await storage.saveSong(Song(id: 'x1', title: 'x1', filePath: ''));
    await storage.saveFolder(Folder(id: 'g', name: 'Group'));
    await storage.saveFolder(
      Folder(id: 'c', name: 'Child', songIds: songIds, parentFolderId: 'g'),
    );
    await storage.saveFolder(
      Folder(id: 'x', name: 'Extra', songIds: ['x1'], position: 1),
    );
    final zipPath = await BackupService.instance.createBackupFile();
    await storage.clearAllData();
    await storage.saveFolder(Folder(id: 'own', name: 'Own'));

    final result = await BackupService.instance.importBackup(
      zipPath,
      limits: const ImportLimits(maxFolders: 3, maxSongsPerFolder: 6),
    );

    expect(result.folders, 2);
    expect(result.skippedFolders, 1);
    expect(result.songs, 6);
    expect(result.skippedSongs, 3);
    final folders = {for (final f in storage.getAllFolders()) f.id: f};
    expect(folders.keys.toSet(), {'own', 'g', 'c'});
    expect(folders['c']!.songIds, songIds.take(6).toList());
    expect(storage.getAllSongs(), hasLength(6));
  });

  test('imports nothing when the folder limit is already reached', () async {
    final storage = StorageService.instance;
    await storage.saveSong(Song(id: 's1', title: 'One', filePath: ''));
    await storage.saveFolder(Folder(id: 'f', name: 'F', songIds: ['s1']));
    final zipPath = await BackupService.instance.createBackupFile();
    await storage.saveFolder(Folder(id: 'own', name: 'Own'));

    final result = await BackupService.instance.importBackup(
      zipPath,
      limits: const ImportLimits(maxFolders: 2, maxSongsPerFolder: 6),
    );

    expect(result.folders, 0);
    expect(result.skippedFolders, 1);
    expect(result.skippedSongs, 1);
    expect(storage.getAllFolders(), hasLength(2));
    expect(storage.getAllSongs(), hasLength(1));
  });

  test('exports only the selected folders with their subfolders', () async {
    final storage = StorageService.instance;
    await storage.saveSong(Song(id: 's1', title: 'One', filePath: ''));
    await storage.saveSong(Song(id: 's2', title: 'Two', filePath: ''));
    await storage.saveSong(Song(id: 's3', title: 'Three', filePath: ''));
    await storage.saveFolder(Folder(id: 'g', name: 'Group'));
    await storage.saveFolder(
      Folder(id: 'c', name: 'Child', songIds: ['s1'], parentFolderId: 'g'),
    );
    await storage.saveFolder(
      Folder(id: 'o', name: 'Other', songIds: ['s2'], position: 1),
    );
    await storage.saveSetting('theme_color', 1);

    final zipPath = await BackupService.instance.createBackupFile(
      folderIds: {'g'},
    );
    final archive = ZipDecoder().decodeBytes(File(zipPath).readAsBytesSync());
    final data =
        jsonDecode(utf8.decode(archive.findFile('backup.json')!.readBytes()!))
            as Map<String, dynamic>;

    expect((data['folders'] as List).map((f) => f['id']).toSet(), {'g', 'c'});
    expect((data['songs'] as List).map((s) => s['id']), ['s1']);
    expect(data['settings'], isEmpty);
  });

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

    await BackupService.instance.importBackup(zipPath);

    expect(storage.getAllSongs().single.filePath, isEmpty);
    expect(storage.getAllSettings(), {'pause_on_tag_removal': true});
    final tutorial = await Hive.openBox<dynamic>('tutorial');
    expect(tutorial.toMap(), {'settings_tutorial_shown': true});
  });

  test('rejects files that are not NFC Radio backups', () async {
    final bogus = File(p.join(tempDir.path, 'bogus.zip'));
    await bogus.writeAsString('not a zip');
    await expectLater(
      BackupService.instance.importBackup(bogus.path),
      throwsA(isA<InvalidBackupException>()),
    );
  });
}
