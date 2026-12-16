import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:nfc_radio/storage/folder.dart';

enum _PreReleaseMode { togglePlayPause, nextTrack, playWhilePresent }

/// Same binary format as the enum adapter of the pre-release build.
class _PreReleaseModeAdapter extends TypeAdapter<_PreReleaseMode> {
  @override
  final int typeId = 3;

  @override
  _PreReleaseMode read(BinaryReader reader) =>
      _PreReleaseMode.values[reader.readByte()];

  @override
  void write(BinaryWriter writer, _PreReleaseMode obj) =>
      writer.writeByte(obj.index);
}

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('legacy_tag_mode_');
    Hive.init(dir.path);
  });

  tearDown(() async {
    await Hive.close();
    Hive.resetAdapters();
    await dir.delete(recursive: true);
  });

  test('reads tag modes stored by the pre-release enum adapter', () async {
    Hive.registerAdapter(_PreReleaseModeAdapter());
    final old = await Hive.openBox<dynamic>('modes');
    await old.put('a', _PreReleaseMode.playWhilePresent);
    await old.put('b', _PreReleaseMode.nextTrack);
    await Hive.close();
    Hive.resetAdapters();

    Hive.registerAdapter(LegacyNfcTagModeAdapter());
    final box = await Hive.openBox<dynamic>('modes');
    expect(box.get('a'), 'playWhilePresent');
    expect(box.get('b'), 'nextTrack');

    // New values are written as plain strings, readable without any adapter
    final fresh = await Hive.openBox<dynamic>('fresh');
    await fresh.put('c', NfcTagMode.togglePlayPause.name);
    await Hive.close();
    Hive.resetAdapters();
    final plain = await Hive.openBox<dynamic>('fresh');
    expect(plain.get('c'), 'togglePlayPause');
  });

  test('folders with pre-release tag modes can be opened', () async {
    Hive.registerAdapter(FolderAdapter());
    Hive.registerAdapter(LegacyNfcTagModeAdapter());
    final box = await Hive.openBox<Folder>('folders');
    await box.put(
      'f',
      Folder(id: 'f', name: 'F', nfcTagMode: NfcTagMode.playWhilePresent),
    );
    await Hive.close();

    final reopened = await Hive.openBox<Folder>('folders');
    expect(reopened.get('f')!.tagMode, NfcTagMode.playWhilePresent);
  });
}
