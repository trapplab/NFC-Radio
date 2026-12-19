import 'package:flutter/foundation.dart';

import 'flavor_config.dart';

// Configuration file to define the build source
class AppConfig {
  /// Lets tests run flavor-specific code independent of the flavor the
  /// project is currently prepared for (see scripts/prepare_flavor.sh).
  @visibleForTesting
  static String? flavorOverride;

  static String get _flavor => flavorOverride ?? FlavorConfig.flavor;

  static bool get isGitHubRelease => _flavor == 'github';
  static bool get isFdroidRelease => _flavor == 'fdroid';
  static bool get isGooglePlayRelease => _flavor == 'play';
}
