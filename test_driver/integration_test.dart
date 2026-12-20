// Host side of integration_test/screenshot_test.dart: stores the screenshots
// in the fastlane metadata (used by F-Droid and the Google Play upload).
//
// Screenshot names are "<fastlane locale>/<file name>". The images are only
// written once all tests passed; then the old images of every captured
// locale are replaced, so the store listing only contains the current set.

import 'dart:io';
import 'dart:typed_data';

import 'package:integration_test/integration_test_driver_extended.dart';

const String _metadataDir = 'fastlane/metadata/android';

Future<void> main() async {
  final screenshots = <String, Map<String, List<int>>>{};

  await integrationDriver(
    onScreenshot: (name, bytes, [args]) async {
      final separator = name.indexOf('/');
      final locale = name.substring(0, separator);
      final fileName = name.substring(separator + 1);

      // PNG header: width and height are stored in the IHDR chunk.
      final header = ByteData.sublistView(Uint8List.fromList(bytes), 16, 24);
      final width = header.getUint32(0);
      final height = header.getUint32(4);
      final longSide = width > height ? width : height;
      final shortSide = width > height ? height : width;
      if (longSide > 2 * shortSide || shortSide < 320 || longSide > 3840) {
        stderr.writeln(
          '❌ $name is ${width}x$height; Google Play needs 320-3840 px '
          'per side and an aspect ratio of at most 2:1',
        );
        return false;
      }

      (screenshots[locale] ??= {})[fileName] = bytes;
      return true;
    },
    // Only called when all tests passed and every screenshot was accepted.
    responseDataCallback: (_) async {
      for (final MapEntry(key: locale, value: files) in screenshots.entries) {
        final dir = Directory('$_metadataDir/$locale/images/phoneScreenshots');
        if (dir.existsSync()) {
          for (final file in dir.listSync().whereType<File>()) {
            if (RegExp(r'\.(png|jpe?g)$').hasMatch(file.path)) {
              file.deleteSync();
            }
          }
        }
        await dir.create(recursive: true);
        for (final MapEntry(key: fileName, value: bytes) in files.entries) {
          await File('${dir.path}/$fileName.png').writeAsBytes(bytes);
          stdout.writeln('📸 ${dir.path}/$fileName.png');
        }
      }
    },
  );
}
