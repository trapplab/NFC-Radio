import 'dart:io';

import '../nearby_platform.dart';
import '../protocol/frames.dart';
import '../protocol/share_session.dart';
import 'lan_discovery.dart';

/// How a receiver can be reached in the local network.
class LanEndpoint {
  final InternetAddress address;
  final int port;
  final String fingerprint;
  final DateTime seen;

  const LanEndpoint({
    required this.address,
    required this.port,
    required this.fingerprint,
    required this.seen,
  });
}

/// How a receiver can be reached via its Wi-Fi Direct group.
class WifiDirectEndpoint {
  final String networkName;
  final String passphrase;
  final String? deviceAddress;
  final int port;
  final String fingerprint;
  final DateTime seen;

  const WifiDirectEndpoint({
    required this.networkName,
    required this.passphrase,
    required this.port,
    required this.fingerprint,
    required this.seen,
    this.deviceAddress,
  });
}

/// A receiver found nearby, possibly via several channels.
class NearbyDevice {
  final String id;
  final String alias;
  final String? appVersion;
  final LanEndpoint? lan;
  final WifiDirectEndpoint? wifiDirect;

  const NearbyDevice({
    required this.id,
    required this.alias,
    this.appVersion,
    this.lan,
    this.wifiDirect,
  });

  NearbyDevice copyWith({
    String? alias,
    String? appVersion,
    LanEndpoint? Function()? lan,
    WifiDirectEndpoint? Function()? wifiDirect,
  }) => NearbyDevice(
    id: id,
    alias: alias ?? this.alias,
    appVersion: appVersion ?? this.appVersion,
    lan: lan != null ? lan() : this.lan,
    wifiDirect: wifiDirect != null ? wifiDirect() : this.wifiDirect,
  );
}

/// Merges discovery results of all channels into one entry per device.
class DeviceRegistry {
  static const Duration lanExpiry = Duration(seconds: 8);
  static const Duration wifiDirectExpiry = Duration(seconds: 90);

  final String ownId;
  final _devices = <String, NearbyDevice>{};

  DeviceRegistry({required this.ownId});

  List<NearbyDevice> get devices =>
      _devices.values.toList()
        ..sort((a, b) => a.alias.toLowerCase().compareTo(b.alias.toLowerCase()));

  /// Returns true if the list changed.
  bool addLan(LanAnnouncement announcement, {DateTime? now}) {
    if (announcement.id == ownId) return false;
    final endpoint = LanEndpoint(
      address: announcement.address,
      port: announcement.port,
      fingerprint: announcement.fingerprint,
      seen: now ?? DateTime.now(),
    );
    final existing = _devices[announcement.id];
    _devices[announcement.id] =
        (existing ??
                NearbyDevice(
                  id: announcement.id,
                  alias: PeerInfo.sanitizeAlias(announcement.alias),
                ))
            .copyWith(
              alias: PeerInfo.sanitizeAlias(announcement.alias),
              appVersion: announcement.appVersion,
              lan: () => endpoint,
            );
    return existing?.lan == null;
  }

  /// Returns true if the list changed.
  bool addWifiDirect(WifiDirectPeer peer, {DateTime? now}) {
    final txt = peer.txt;
    final id = txt['id'];
    final fp = txt['fp'];
    final port = int.tryParse(txt['pt'] ?? '');
    final networkName = txt['nn'];
    final passphrase = txt['pw'];
    if (txt['v'] != '$shareProtocolVersion' ||
        id == null ||
        id.isEmpty ||
        id == ownId ||
        fp == null ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(fp) ||
        port == null ||
        port <= 0 ||
        port > 65535 ||
        networkName == null ||
        !networkName.startsWith('DIRECT-') ||
        passphrase == null ||
        passphrase.length < 8 ||
        passphrase.length > 63) {
      return false;
    }
    final endpoint = WifiDirectEndpoint(
      networkName: networkName,
      passphrase: passphrase,
      deviceAddress: peer.deviceAddress,
      port: port,
      fingerprint: fp,
      seen: now ?? DateTime.now(),
    );
    final alias = PeerInfo.sanitizeAlias(txt['al'] ?? '?');
    final existing = _devices[id];
    _devices[id] = (existing ?? NearbyDevice(id: id, alias: alias)).copyWith(
      alias: existing?.lan != null ? null : alias,
      wifiDirect: () => endpoint,
    );
    return existing?.wifiDirect == null;
  }

  /// Drops channels that were not seen recently. Returns true if the list
  /// changed.
  bool prune({DateTime? now}) {
    final time = now ?? DateTime.now();
    var changed = false;
    for (final id in _devices.keys.toList()) {
      var device = _devices[id]!;
      if (device.lan != null &&
          time.difference(device.lan!.seen) > lanExpiry) {
        device = device.copyWith(lan: () => null);
        changed = true;
      }
      if (device.wifiDirect != null &&
          time.difference(device.wifiDirect!.seen) > wifiDirectExpiry) {
        device = device.copyWith(wifiDirect: () => null);
        changed = true;
      }
      if (device.lan == null && device.wifiDirect == null) {
        _devices.remove(id);
      } else {
        _devices[id] = device;
      }
    }
    return changed;
  }

  void clear() => _devices.clear();
}
