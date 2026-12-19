import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:nfc_radio/services/backup_service.dart';
import 'package:nfc_radio/storage/folder.dart';
import 'package:nfc_radio/storage/song.dart';
import 'package:nfc_radio/storage/storage_service.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory rootDir;
  late Directory supportDir;

  setUpAll(() async {
    rootDir = await Directory.systemTemp.createTemp('share_backup_test_');
    supportDir = await Directory(p.join(rootDir.path, 'support')).create();
    final docsDir = await Directory(p.join(rootDir.path, 'docs')).create();
    final tempDir = await Directory(p.join(rootDir.path, 'tmp')).create();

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

  Future<String> audio(String name, List<int> bytes) async {
    final file = File(p.join(supportDir.path, 'audio', name));
    await file.create(recursive: true);
    await file.writeAsBytes(bytes);
    return file.path;
  }

  Map<String, dynamic> readData(String zipPath) {
    final archive = ZipDecoder().decodeBytes(File(zipPath).readAsBytesSync());
    return jsonDecode(utf8.decode(archive.findFile('backup.json')!.content))
        as Map<String, dynamic>;
  }

  /// Sender data: group "Kids" with subfolder "Bedtime", and folder "Car".
  Future<void> createSenderData() async {
    final storage = StorageService.instance;
    await storage.saveSong(
      Song(
        id: 's1',
        title: 'Gruffalo',
        filePath: await audio('a.mp3', [1, 2, 3]),
        connectedNfcUuid: 'tag-song',
        isLoopEnabled: true,
        rememberPosition: true,
        savedPositionMs: 5000,
      ),
    );
    await storage.saveSong(
      Song(id: 's2', title: 'Lullaby', filePath: await audio('b.mp3', [4, 5])),
    );
    await storage.saveSong(
      Song(
        id: 's3',
        title: 'Road song',
        filePath: await audio('c.mp3', [6]),
        connectedNfcUuid: 'tag-song',
      ),
    );
    await storage.saveFolder(Folder(id: 'kids', name: 'Kids', position: 0));
    await storage.saveFolder(
      Folder(
        id: 'bed',
        name: 'Bedtime',
        parentFolderId: 'kids',
        songIds: ['s1', 's2'],
        connectedNfcUuid: 'tag-folder',
        nfcTagMode: NfcTagMode.playWhilePresent,
        isShuffleEnabled: true,
        isLoopPlaylistEnabled: true,
        isExpanded: true,
        lastPlayedSongIndex: 1,
        lastPlayedPositionMs: 999,
      ),
    );
    await storage.saveFolder(
      Folder(id: 'car', name: 'Car', position: 1, songIds: ['s3']),
    );
    await storage.saveSetting('theme_color', 42);
  }

  test('share contains folders with settings and tags, but no app settings '
      'or playback state', () async {
    await createSenderData();
    final package = await BackupService.instance.createShareFile(
      folderIds: {'kids'},
      looseSongsFolderName: 'Shared',
    );

    final data = readData(package.path);
    expect(data['kind'], 'share');
    expect(data['settings'], isEmpty);
    expect(data['tutorial'], isEmpty);
    final folders = {
      for (final f in data['folders'] as List) f['id']: f as Map,
    };
    expect(folders.keys, ['kids', 'bed']);
    final bed = folders['bed']!;
    expect(bed['connectedNfcUuid'], 'tag-folder');
    expect(bed['nfcTagMode'], 'playWhilePresent');
    expect(bed['isShuffleEnabled'], isTrue);
    expect(bed['isLoopPlaylistEnabled'], isTrue);
    expect(bed['isExpanded'], isFalse);
    expect(bed['lastPlayedSongIndex'], isNull);
    expect(bed['lastPlayedPositionMs'], isNull);
    final songs = {for (final s in data['songs'] as List) s['id']: s as Map};
    expect(songs.keys.toSet(), {'s1', 's2'});
    expect(songs['s1']!['savedPositionMs'], isNull);
    expect(songs['s1']!['rememberPosition'], isTrue);
    expect(songs['s1']!['isLoopEnabled'], isTrue);
    expect(songs['s1']!['connectedNfcUuid'], 'tag-song');
    expect(songs['s1']!['filePath'], '');
    expect(songs['s1']!['sha256'], matches(RegExp(r'^[0-9a-f]{64}$')));

    final summary = package.summary;
    expect(summary.folders.map((f) => f.name), ['Kids', 'Bedtime']);
    expect(summary.folders[1].parent, 0);
    expect(summary.rootFolders.single.name, 'Kids');
    expect(summary.songCount, 2);
    expect(summary.tagCount, 2);
    expect(summary.totalBytes, File(package.path).lengthSync());
    expect(summary.mergeable, isFalse);
  });

  test('single songs are packed into one folder without duplicate tags', () async {
    await createSenderData();
    final package = await BackupService.instance.createShareFile(
      songIds: ['s3', 's1'],
      looseSongsFolderName: 'Shared',
    );
    final data = readData(package.path);
    final folder = (data['folders'] as List).single as Map;
    expect(folder['name'], 'Shared');
    expect(folder['songIds'], ['s3', 's1']);
    expect(folder['connectedNfcUuid'], isNull);
    final tags = [
      for (final s in data['songs'] as List) s['connectedNfcUuid'],
    ];
    expect(tags.where((t) => t == 'tag-song'), hasLength(1));
    expect(package.summary.mergeable, isTrue);

    final fromOneFolder = await BackupService.instance.createShareFile(
      songIds: ['s2'],
      looseSongsFolderName: 'Shared',
    );
    expect(fromOneFolder.summary.folders.single.name, 'Bedtime');
  });

  test('import keeps the receiver\'s tags and ignores share settings', () async {
    await createSenderData();
    final package = await BackupService.instance.createShareFile(
      folderIds: {'kids'},
      looseSongsFolderName: 'Shared',
    );
    final zipPath = '${package.path}.copy';
    await File(package.path).copy(zipPath);

    final storage = StorageService.instance;
    await storage.clearAllData();
    await storage.saveSong(
      Song(id: 'own', title: 'Own', filePath: '', connectedNfcUuid: 'tag-song'),
    );
    await storage.saveFolder(Folder(id: 'mine', name: 'Mine', songIds: ['own']));

    final result = await BackupService.instance.importBackup(zipPath);
    expect(result.folders, 2);
    expect(result.songs, 2);
    expect(result.unlinkedTags, 1);
    expect(storage.getSetting('theme_color'), isNull);

    final own = storage.getSong('own')!;
    expect(own.connectedNfcUuid, 'tag-song');
    final bed = storage.getAllFolders().firstWhere((f) => f.name == 'Bedtime');
    expect(bed.connectedNfcUuid, 'tag-folder');
    expect(bed.tagMode, NfcTagMode.playWhilePresent);
    expect(bed.isShuffleEnabled, isTrue);
    final gruffalo = storage.getAllSongs().firstWhere(
      (s) => s.title == 'Gruffalo',
    );
    expect(gruffalo.connectedNfcUuid, isNull);
    expect(gruffalo.rememberPosition, isTrue);
    expect(File(gruffalo.filePath).readAsBytesSync(), [1, 2, 3]);
  });

  test('merges songs into an existing folder, skipping known audio', () async {
    await createSenderData();
    final package = await BackupService.instance.createShareFile(
      folderIds: {'bed'},
      looseSongsFolderName: 'Shared',
    );
    expect(package.summary.mergeable, isTrue);

    final storage = StorageService.instance;
    await storage.clearAllData();
    await storage.saveSong(
      Song(
        id: 'own',
        title: 'Same audio',
        filePath: await audio('own.mp3', [4, 5]),
      ),
    );
    await storage.saveSong(
      Song(id: 'other', title: 'Other', filePath: '', connectedNfcUuid: 'x'),
    );
    await storage.saveFolder(
      Folder(
        id: 'target',
        name: 'Evening',
        songIds: ['own', 'other'],
        connectedNfcUuid: 'target-tag',
        nfcTagMode: NfcTagMode.nextTrack,
      ),
    );

    final result = await BackupService.instance.importBackup(
      package.path,
      target: const ImportTarget.mergeInto('target'),
    );
    expect(result.folders, 0);
    expect(result.songs, 1);
    expect(result.duplicatesSkipped, 1);
    expect(result.mergedIntoFolderId, 'target');

    final folders = storage.getAllFolders();
    expect(folders, hasLength(1));
    final target = folders.single;
    expect(target.name, 'Evening');
    expect(target.connectedNfcUuid, 'target-tag');
    expect(target.tagMode, NfcTagMode.nextTrack);
    expect(target.isShuffleEnabled, isFalse);
    expect(target.songIds, hasLength(3));
    expect(target.songIds.take(2), ['own', 'other']);
    final added = storage.getSong(target.songIds.last)!;
    expect(added.title, 'Gruffalo');
    expect(added.connectedNfcUuid, 'tag-song');
  });

  test('untrusted import accepts real shares and rejects compressed ZIPs', () async {
    await createSenderData();
    final package = await BackupService.instance.createShareFile(
      folderIds: {'car'},
      looseSongsFolderName: 'Shared',
    );
    expect(package.summary.folders.single.songs, [0]);
    final storage = StorageService.instance;
    await storage.clearAllData();

    final result = await BackupService.instance.importBackup(
      package.path,
      maxExtractedBytes: File(package.path).lengthSync(),
    );
    expect(result.songs, 1);

    final bombPath = p.join(rootDir.path, 'bomb.zip');
    final archive = Archive()
      ..add(
        ArchiveFile.string(
          'backup.json',
          jsonEncode({
            'format': 'nfc_radio_backup',
            'formatVersion': 1,
            'kind': 'share',
            'folders': [
              {'id': 'b', 'name': 'Bomb', 'songIds': ['x']},
            ],
            'songs': [
              {
                'id': 'x',
                'title': 'x',
                'filePath': '',
                'archivePath': 'audio/x/x.mp3',
              },
            ],
          }),
        ),
      )
      ..add(ArchiveFile.bytes('audio/x/x.mp3', List<int>.filled(1 << 20, 0)));
    File(bombPath).writeAsBytesSync(ZipEncoder().encode(archive));
    expect(File(bombPath).lengthSync(), lessThan(1 << 16));

    await expectLater(
      BackupService.instance.importBackup(
        bombPath,
        maxExtractedBytes: File(bombPath).lengthSync(),
      ),
      throwsA(isA<InvalidBackupException>()),
    );
    expect(storage.getAllFolders().map((f) => f.name), ['Car']);
  });

  test('merge respects the free song limit and needs a single folder', () async {
    await createSenderData();
    final single = await BackupService.instance.createShareFile(
      folderIds: {'bed'},
      looseSongsFolderName: 'Shared',
    );
    final group = await BackupService.instance.createShareFile(
      folderIds: {'kids'},
      looseSongsFolderName: 'Shared',
    );

    final storage = StorageService.instance;
    await storage.clearAllData();
    await storage.saveFolder(
      Folder(id: 'target', name: 'Full', songIds: ['a', 'b', 'c', 'd', 'e']),
    );

    final result = await BackupService.instance.importBackup(
      single.path,
      target: const ImportTarget.mergeInto('target'),
      limits: const ImportLimits(maxFolders: 2, maxSongsPerFolder: 6),
    );
    expect(result.songs, 1);
    expect(result.skippedSongs, 1);
    expect(storage.getAllFolders().single.songIds, hasLength(6));

    await expectLater(
      BackupService.instance.importBackup(
        group.path,
        target: const ImportTarget.mergeInto('target'),
      ),
      throwsA(isA<InvalidBackupException>()),
    );
    expect(storage.getAllFolders().single.songIds, hasLength(6));
  });
}
