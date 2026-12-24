import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:nfc_radio/config/config.dart';
import 'package:nfc_radio/storage/folder.dart';
import 'package:nfc_radio/storage/song.dart';
import 'package:nfc_radio/storage/song_files.dart';
import 'package:nfc_radio/storage/storage_service.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory rootDir;
  final storage = StorageService.instance;

  setUpAll(() async {
    AppConfig.flavorOverride = 'fdroid';
    rootDir = await Directory.systemTemp.createTemp('song_copy_test_');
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

  String audioFile(String name) {
    final file = File(p.join(rootDir.path, name))..writeAsStringSync(name);
    return file.path;
  }

  Future<(SongProvider, FolderProvider)> providers() async {
    final songs = SongProvider();
    final folders = FolderProvider();
    await songs.initialize();
    await folders.initialize();
    return (songs, folders);
  }

  test('copy creates an independent song with its own file', () async {
    final path = audioFile('song.mp3');
    await storage.saveSong(
      Song(
        id: 's1',
        title: 'Song',
        filePath: path,
        connectedNfcUuid: 'tag',
        isLoopEnabled: true,
        rememberPosition: true,
        savedPositionMs: 5000,
      ),
    );
    await storage.saveFolder(Folder(id: 'a', name: 'A', songIds: ['s1']));
    await storage.saveFolder(Folder(id: 'b', name: 'B'));
    final (songs, folders) = await providers();

    final result = await folders.copySongToFolder('s1', 'b', songs);

    expect(result.success, isTrue);
    final copyId = result.copiedSongId!;
    expect(copyId, isNot('s1'));
    expect(folders.folders.firstWhere((f) => f.id == 'a').songIds, ['s1']);
    expect(folders.folders.firstWhere((f) => f.id == 'b').songIds, [copyId]);

    final copy = songs.songs.firstWhere((s) => s.id == copyId);
    expect(copy.filePath, isNot(path));
    expect(File(copy.filePath).readAsStringSync(), 'song.mp3');
    expect(copy.connectedNfcUuid, 'tag');
    expect(copy.isLoopEnabled, isTrue);
    expect(copy.rememberPosition, isTrue);
    expect(copy.savedPositionMs, isNull);

    await SongFiles.deleteIfUnused(path, 's1', songs.songs);
    songs.removeSong('s1');
    expect(File(path).existsSync(), isFalse);
    expect(File(copy.filePath).existsSync(), isTrue);
  });

  test('copy without NFC keeps the tag on the original', () async {
    await storage.saveSong(
      Song(
        id: 's1',
        title: 'Song',
        filePath: audioFile('a.mp3'),
        connectedNfcUuid: 'tag',
      ),
    );
    await storage.saveSong(
      Song(
        id: 's2',
        title: 'Other',
        filePath: audioFile('b.mp3'),
        connectedNfcUuid: 'tag',
      ),
    );
    await storage.saveFolder(Folder(id: 'a', name: 'A', songIds: ['s1']));
    await storage.saveFolder(Folder(id: 'b', name: 'B', songIds: ['s2']));
    final (songs, folders) = await providers();

    final conflict = await folders.copySongToFolder('s1', 'b', songs);
    expect(conflict.reason, MoveFailureReason.nfcConflict);

    final result = await folders.copySongToFolder(
      's1',
      'b',
      songs,
      withNfc: false,
      checkNfcConflict: false,
    );
    expect(result.success, isTrue);
    expect(
      songs.songs
          .firstWhere((s) => s.id == result.copiedSongId)
          .connectedNfcUuid,
      isNull,
    );
    expect(songs.songs.firstWhere((s) => s.id == 's1').connectedNfcUuid, 'tag');
  });

  test('separates songs shared between folders by older versions', () async {
    final path = audioFile('shared.mp3');
    await storage.saveSong(
      Song(
        id: 's1',
        title: 'Shared',
        filePath: path,
        connectedNfcUuid: 'tag',
        rememberPosition: true,
        savedPositionMs: 1234,
      ),
    );
    await storage.saveFolder(Folder(id: 'a', name: 'A', songIds: ['s1']));
    await storage.saveFolder(Folder(id: 'b', name: 'B', songIds: ['s1']));
    final (songs, folders) = await providers();

    final created = await folders.separateSharedSongs(songs);

    expect(created, hasLength(1));
    expect(storage.getAllFolders().firstWhere((f) => f.id == 'a').songIds, [
      's1',
    ]);
    expect(storage.getAllFolders().firstWhere((f) => f.id == 'b').songIds, [
      created.single,
    ]);
    final copy = storage.getSong(created.single)!;
    expect(copy.filePath, isNot(path));
    expect(File(copy.filePath).existsSync(), isTrue);
    expect(copy.connectedNfcUuid, 'tag');
    expect(copy.rememberPosition, isTrue);
    expect(copy.savedPositionMs, 1234);

    expect(await folders.separateSharedSongs(songs), isEmpty);
  });

  test('separates a song listed twice in one folder without its tag', () async {
    await storage.saveSong(
      Song(
        id: 's1',
        title: 'Twice',
        filePath: audioFile('twice.mp3'),
        connectedNfcUuid: 'tag',
      ),
    );
    await storage.saveFolder(
      Folder(id: 'a', name: 'A', songIds: ['s1', 'x', 's1']),
    );
    final (songs, folders) = await providers();

    final created = await folders.separateSharedSongs(songs);

    expect(created, hasLength(1));
    expect(storage.getAllFolders().single.songIds, ['s1', 'x', created.single]);
    expect(storage.getSong(created.single)!.connectedNfcUuid, isNull);
  });

  test('does not delete a file another song still uses', () async {
    final path = audioFile('template.wav');
    final songs = [
      Song(id: 's1', title: 'A', filePath: path),
      Song(id: 's2', title: 'B', filePath: path),
    ];

    await SongFiles.deleteIfUnused(path, 's1', songs);
    expect(File(path).existsSync(), isTrue);

    await SongFiles.deleteIfUnused(path, 's1', [songs.first]);
    expect(File(path).existsSync(), isFalse);
  });
}
