import 'package:hive_ce/hive_ce.dart';

import 'protocol/share_session.dart';

/// A device this one has shared with before. The [fingerprint] was confirmed
/// with the verification code during that first share, so later shares with
/// the same fingerprint need no code check.
class TrustedDevice {
  final String id;
  final String alias;
  final String fingerprint;
  final DateTime lastShared;

  const TrustedDevice({
    required this.id,
    required this.alias,
    required this.fingerprint,
    required this.lastShared,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'alias': alias,
    'fp': fingerprint,
    'last': lastShared.millisecondsSinceEpoch,
  };

  static TrustedDevice? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final alias = raw['alias'];
    final fp = raw['fp'];
    final last = raw['last'];
    if (id is! String || alias is! String || fp is! String || last is! int) {
      return null;
    }
    return TrustedDevice(
      id: id,
      alias: alias,
      fingerprint: fp,
      lastShared: DateTime.fromMillisecondsSinceEpoch(last),
    );
  }
}

/// Devices remembered after a successful share, stored in the (never backed
/// up) nearby share box.
class TrustedDevices {
  static const String _key = 'trusted_devices';
  static const int maxDevices = 100;

  final Box<dynamic> _box;
  final List<TrustedDevice> _devices;

  TrustedDevices._(this._box, this._devices);

  static Future<TrustedDevices> open(String boxName) async {
    final box = await Hive.openBox<dynamic>(boxName);
    final raw = box.get(_key);
    final devices = [
      if (raw is List)
        for (final entry in raw) ?TrustedDevice.fromJson(entry),
    ];
    return TrustedDevices._(box, devices);
  }

  /// Most recently used first.
  List<TrustedDevice> get all =>
      List.unmodifiable(_devices..sort((a, b) => b.lastShared.compareTo(a.lastShared)));

  bool isTrusted(String fingerprint) =>
      _devices.any((d) => d.fingerprint == fingerprint);

  /// Whether a device that calls itself [id] was trusted with another
  /// certificate: either it was reinstalled or someone pretends to be it.
  bool identityChanged(String id, String fingerprint) =>
      !isTrusted(fingerprint) &&
      _devices.any((d) => d.id == id && d.fingerprint != fingerprint);

  Future<void> remember({
    required String id,
    required String alias,
    required String fingerprint,
    DateTime? now,
  }) async {
    _devices.removeWhere((d) => d.fingerprint == fingerprint || d.id == id);
    _devices.add(
      TrustedDevice(
        id: id,
        alias: PeerInfo.sanitizeAlias(alias),
        fingerprint: fingerprint,
        lastShared: now ?? DateTime.now(),
      ),
    );
    final ordered = all;
    _devices
      ..clear()
      ..addAll(ordered.take(maxDevices));
    await _save();
  }

  Future<void> forget(String fingerprint) async {
    _devices.removeWhere((d) => d.fingerprint == fingerprint);
    await _save();
  }

  Future<void> _save() =>
      _box.put(_key, [for (final d in _devices) d.toJson()]);
}
