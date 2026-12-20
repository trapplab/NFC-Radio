// Takes the store screenshots for every app language.
//
// Run with scripts/take_screenshots.sh (needs a running Android emulator or
// device). The images are written by test_driver/integration_test.dart to
// fastlane/metadata/android/<locale>/images/phoneScreenshots/.

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import 'package:nfc_radio/audio/music_player.dart';
import 'package:nfc_radio/config/config.dart';
import 'package:nfc_radio/l10n/app_localizations.dart';
import 'package:nfc_radio/lockscreen/dimmed_mode_service.dart';
import 'package:nfc_radio/main.dart';
import 'package:nfc_radio/nfc/nfc_music_mapping.dart';
import 'package:nfc_radio/nfc/nfc_service.dart';
import 'package:nfc_radio/storage/folder.dart';
import 'package:nfc_radio/storage/song.dart';
import 'package:nfc_radio/storage/storage_service.dart';
import 'package:nfc_radio/tutorial/tutorial_service.dart';

/// App locale -> fastlane metadata directory.
const Map<String, String> _fastlaneLocales = {
  'en': 'en-US',
  'de': 'de-DE',
  'es': 'es-ES',
  'fr': 'fr-FR',
  'it': 'it-IT',
};

class _DemoFolder {
  const _DemoFolder(this.name, this.songs, {this.expanded = false});
  final String name;
  final List<String> songs;
  final bool expanded;
}

const Map<String, List<_DemoFolder>> _demoData = {
  'en': [
    _DemoFolder('Animal Sounds', [
      'Cow', 'Dog', 'Cat', 'Horse', 'Sheep', 'Rooster', //
    ], expanded: true),
    _DemoFolder('Bedtime Stories', [
      'The Little Bear',
      'Moon Journey',
      'Sleepy Owl',
    ]),
    _DemoFolder('Lullabies', [
      'Twinkle, Twinkle',
      'Rock-a-bye Baby',
      'Hush, Little Baby',
    ]),
  ],
  'de': [
    _DemoFolder('Tierstimmen', [
      'Kuh', 'Hund', 'Katze', 'Pferd', 'Schaf', 'Hahn', //
    ], expanded: true),
    _DemoFolder('Gute-Nacht-Geschichten', [
      'Der kleine Bär',
      'Reise zum Mond',
      'Die müde Eule',
    ]),
    _DemoFolder('Schlaflieder', [
      'Weißt du, wie viel Sternlein stehen',
      'Schlaf, Kindlein, schlaf',
      'Guten Abend, gut Nacht',
    ]),
  ],
  'es': [
    _DemoFolder('Sonidos de animales', [
      'Vaca', 'Perro', 'Gato', 'Caballo', 'Oveja', 'Gallo', //
    ], expanded: true),
    _DemoFolder('Cuentos para dormir', [
      'El osito',
      'Viaje a la luna',
      'El búho dormilón',
    ]),
    _DemoFolder('Canciones de cuna', [
      'Estrellita',
      'Duérmete niño',
      'Arrorró mi niño',
    ]),
  ],
  'fr': [
    _DemoFolder('Cris des animaux', [
      'Vache', 'Chien', 'Chat', 'Cheval', 'Mouton', 'Coq', //
    ], expanded: true),
    _DemoFolder('Histoires du soir', [
      'Le petit ours',
      'Voyage sur la lune',
      'Le hibou endormi',
    ]),
    _DemoFolder('Berceuses', [
      'Ah ! vous dirai-je, maman',
      'Fais dodo',
      'Au clair de la lune',
    ]),
  ],
  'it': [
    _DemoFolder('Versi degli animali', [
      'Mucca', 'Cane', 'Gatto', 'Cavallo', 'Pecora', 'Gallo', //
    ], expanded: true),
    _DemoFolder('Storie della buonanotte', [
      'Il piccolo orso',
      'Viaggio sulla luna',
      'Il gufo assonnato',
    ]),
    _DemoFolder('Ninne nanne', [
      'Stella stellina',
      'Ninna nanna, ninna oh',
      'Fai la nanna',
    ]),
  ],
};

/// Index of the song in the first folder that is shown as playing.
const int _playingSong = 1;

/// Songs of the first folder that have an NFC tag connected.
const Set<int> _songsWithTag = {0, 1, 3};

/// Writes a silent mono 8 kHz WAV file, so playback works without real audio.
Future<void> _writeSilentWav(File file, Duration length) async {
  const sampleRate = 8000;
  final samples = sampleRate * length.inSeconds;
  final header = ByteData(44)
    ..setUint32(0, 0x52494646) // RIFF
    ..setUint32(4, 36 + samples, Endian.little)
    ..setUint32(8, 0x57415645) // WAVE
    ..setUint32(12, 0x666d7420) // fmt
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little) // PCM
    ..setUint16(22, 1, Endian.little) // mono
    ..setUint32(24, sampleRate, Endian.little)
    ..setUint32(28, sampleRate, Endian.little)
    ..setUint16(32, 1, Endian.little)
    ..setUint16(34, 8, Endian.little) // 8 bit
    ..setUint32(36, 0x64617461) // data
    ..setUint32(40, samples, Endian.little);
  final bytes = BytesBuilder(copy: false)
    ..add(header.buffer.asUint8List())
    ..add(Uint8List(samples)..fillRange(0, samples, 128));
  await file.writeAsBytes(bytes.takeBytes(), flush: true);
}

String _tagUid(int index) =>
    '04${(0xA1B2C3D4E5F6 + index * 0x1F2E3D).toRadixString(16).toUpperCase()}';

Future<void> _seedDemoData(String languageCode) async {
  final storage = StorageService.instance;
  await storage.initialize();
  await storage.clearAllData();

  final audioDir = Directory(
    '${(await getApplicationDocumentsDirectory()).path}/screenshot_demo',
  );
  await audioDir.create(recursive: true);

  var tagIndex = 0;
  final folders = _demoData[languageCode]!;
  for (var f = 0; f < folders.length; f++) {
    final demo = folders[f];
    final songIds = <String>[];
    for (var s = 0; s < demo.songs.length; s++) {
      final id = 'demo_${f}_$s';
      final file = File('${audioDir.path}/$id.wav');
      final isPlaying = f == 0 && s == _playingSong;
      await _writeSilentWav(file, Duration(seconds: isPlaying ? 154 : 1));
      final tag = f == 0 && _songsWithTag.contains(s)
          ? _tagUid(tagIndex++)
          : null;
      await storage.saveSong(
        Song(
          id: id,
          title: demo.songs[s],
          filePath: file.path,
          connectedNfcUuid: tag,
        ),
      );
      if (tag != null) {
        await storage.saveMapping(NFCMusicMapping(nfcUuid: tag, songId: id));
      }
      songIds.add(id);
    }
    await storage.saveFolder(
      Folder(
        id: 'demo_folder_$f',
        name: demo.name,
        songIds: songIds,
        isExpanded: demo.expanded,
        position: f,
        connectedNfcUuid: f > 0 ? _tagUid(100 + f) : null,
        nfcTagMode: NfcTagMode.togglePlayPause,
      ),
    );
  }

  final tutorial = TutorialService.instance;
  await tutorial.initialize();
  await tutorial.markTutorialShown();
  await tutorial.markSongDialogTutorialShown();
  await tutorial.markNfcConnectionTutorialShown();
  await tutorial.markSettingsTutorialShown();
}

/// Pumps frames for [duration] in real time. pumpAndSettle would never
/// return while the player updates its position.
Future<void> _wait(WidgetTester tester, [int milliseconds = 800]) async {
  final end = DateTime.now().add(Duration(milliseconds: milliseconds));
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void _clearSnackBars(WidgetTester tester) {
  for (final messenger in tester.stateList<ScaffoldMessengerState>(
    find.byType(ScaffoldMessenger),
  )) {
    messenger.clearSnackBars();
  }
}

Future<void> _closeBottomSheet(WidgetTester tester) async {
  tester.state<NavigatorState>(find.byType(Navigator).first).pop();
  await _wait(tester);
}

/// Debug builds show the debug banner and debug-only UI, so their
/// screenshots must never end up in the store listing. Debug runs still go
/// through all steps (useful as a dry run) but do not capture anything.
const bool _captureScreenshots = !kDebugMode;

final GlobalKey _screenKey = GlobalKey();

/// Renders the whole app (including dialogs, sheets and drawers, which live
/// in its overlay) to a PNG in physical pixels. Unlike
/// [IntegrationTestWidgetsFlutterBinding.takeScreenshot] this does not
/// depend on the platform surface (PixelCopy fails on some emulators).
/// The image is reported like takeScreenshot does, so the driver receives it
/// via onScreenshot.
Future<void> _capture(
  WidgetTester tester,
  IntegrationTestWidgetsFlutterBinding binding,
  String name,
) async {
  final boundary =
      _screenKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(
    pixelRatio: tester.view.devicePixelRatio,
  );
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  final reportData = binding.reportData ??= <String, dynamic>{};
  final screenshots =
      (reportData['screenshots'] ??= <dynamic>[]) as List<dynamic>;
  screenshots.add(<String, dynamic>{
    'screenshotName': name,
    'bytes': png!.buffer.asUint8List(),
  });
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // Hides update checks and the premium upgrade button.
    AppConfig.flavorOverride = 'fdroid';
    NFCService.simulateNfcReader = true;
    // The app fills the whole screen, so the screenshots have the exact
    // screen resolution (set by scripts/take_screenshots.sh).
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  });

  for (final entry in _fastlaneLocales.entries) {
    final languageCode = entry.key;
    final outputDir = entry.value;

    testWidgets('screenshots $languageCode', (tester) async {
      final locale = Locale(languageCode);
      final l10n = lookupAppLocalizations(locale);
      var number = 0;

      Future<void> shot(String name) async {
        _clearSnackBars(tester);
        await _wait(tester, 400);
        number++;
        if (_captureScreenshots) {
          await _capture(tester, binding, '$outputDir/${number}_$name');
        } else {
          debugPrint('Debug run, not capturing $outputDir/${number}_$name');
        }
      }

      await _seedDemoData(languageCode);
      await tester.pumpWidget(
        RepaintBoundary(
          key: _screenKey,
          child: NFCJukeboxApp(key: ValueKey(languageCode), locale: locale),
        ),
      );
      await _wait(tester, 2500);

      final folders = _demoData[languageCode]!;
      final firstFolder = folders.first;

      // 1. Home screen with a playing song
      await tester.tap(find.text(firstFolder.songs[_playingSong]));
      await _wait(tester, 2000);
      await shot('home');

      // 2. Edit song dialog with connected NFC tag
      await tester.longPress(find.text(firstFolder.songs.first));
      await _wait(tester);
      await tester.tap(find.text(l10n.editSong));
      await _wait(tester, 1200);
      await shot('edit_song');
      await tester.tap(find.text(l10n.cancel).last);
      await _wait(tester);

      // 3. Folder actions (tag mode, shuffle, loop)
      await tester.tap(find.byTooltip(l10n.moreActions).first);
      await _wait(tester, 1200);
      await shot('folder_actions');
      await _closeBottomSheet(tester);

      // 4. Quick connect tag mode
      await tester.tap(find.byTooltip(l10n.quickConnectTagMode));
      await _wait(tester);
      await tester.tap(find.text(firstFolder.songs[4]));
      await _wait(tester);
      await shot('quick_connect');
      await tester.tap(find.text(l10n.done));
      await _wait(tester);

      // 5. Settings
      await tester.tap(find.byTooltip(l10n.settingsTitle));
      await _wait(tester, 2500);
      await shot('settings');
      tester.state<ScaffoldState>(find.byType(Scaffold).first).closeEndDrawer();
      await _wait(tester);

      // 6. Lock screen
      final context = tester.element(find.byType(NFCJukeboxHomePage));
      Provider.of<DimmedModeService>(context, listen: false).enableDimmedMode();
      await _wait(tester, 1200);
      await shot('lock_screen');
      Provider.of<DimmedModeService>(
        context,
        listen: false,
      ).disableDimmedMode();
      await _wait(tester);

      await Provider.of<MusicPlayer>(context, listen: false).stopMusic();
      await _wait(tester, 500);
      await tester.pumpWidget(const SizedBox.shrink());
      await _wait(tester, 500);
    });
  }
}
