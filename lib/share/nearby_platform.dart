import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What the device supports for nearby share right now.
class NearbyCapabilities {
  final int sdkInt;
  final bool wifiDirect;
  final bool wifiEnabled;
  final bool locationEnabled;
  final String? deviceName;

  const NearbyCapabilities({
    this.sdkInt = 0,
    this.wifiDirect = false,
    this.wifiEnabled = true,
    this.locationEnabled = true,
    this.deviceName,
  });

  /// Wi-Fi Direct needs location services on Android 10-12.
  bool get needsLocationForWifiDirect => sdkInt >= 29 && sdkInt <= 32;
}

/// A receiver announced via Wi-Fi Direct service discovery.
class WifiDirectPeer {
  final Map<String, String> txt;
  final String? deviceAddress;

  const WifiDirectPeer({required this.txt, this.deviceAddress});
}

/// Android-specific parts of nearby share (Wi-Fi Direct, multicast lock,
/// device information). Everything is a no-op on other platforms.
class NearbyPlatform {
  static const MethodChannel _methods = MethodChannel(
    'com.trapplab.nfc_radio/nearby',
  );
  static const EventChannel _events = EventChannel(
    'com.trapplab.nfc_radio/nearby_events',
  );

  static final NearbyPlatform instance = NearbyPlatform();

  bool get _supported => !kIsWeb && Platform.isAndroid;

  Stream<WifiDirectPeer>? _peers;

  Future<NearbyCapabilities> capabilities() async {
    if (!_supported) {
      return NearbyCapabilities(deviceName: _hostName());
    }
    try {
      final raw = await _methods.invokeMapMethod<String, dynamic>(
        'capabilities',
      );
      return NearbyCapabilities(
        sdkInt: raw?['sdkInt'] as int? ?? 0,
        wifiDirect: raw?['wifiDirect'] == true,
        wifiEnabled: raw?['wifiEnabled'] != false,
        locationEnabled: raw?['locationEnabled'] != false,
        deviceName: raw?['deviceName'] as String?,
      );
    } on PlatformException catch (e) {
      debugPrint('⚠️ Nearby capabilities failed: $e');
      return const NearbyCapabilities();
    } on MissingPluginException {
      return const NearbyCapabilities();
    }
  }

  String? _hostName() {
    try {
      return Platform.localHostname;
    } catch (_) {
      return null;
    }
  }

  Future<void> acquireMulticastLock() => _call('acquireMulticastLock');

  Future<void> releaseMulticastLock() => _call('releaseMulticastLock');

  Future<void> openWifiSettings() => _call('openWifiSettings');

  Future<void> openLocationSettings() => _call('openLocationSettings');

  /// Free space at [path], or null if unknown.
  Future<int?> freeBytes(String path) async {
    if (!_supported) return null;
    try {
      return await _methods.invokeMethod<int>('freeBytes', {'path': path});
    } catch (e) {
      return null;
    }
  }

  /// Opens a Wi-Fi Direct group and announces it. Throws a
  /// [PlatformException] (code `PERMISSION`, `UNSUPPORTED`, ...) on failure.
  Future<void> startWifiDirectReceiver({
    required String networkName,
    required String passphrase,
    required Map<String, String> txt,
  }) async {
    if (!_supported) throw MissingPluginException();
    await _methods.invokeMethod<void>('startReceiver', {
      'networkName': networkName,
      'passphrase': passphrase,
      'txt': txt,
    });
  }

  Future<void> stopWifiDirectReceiver() => _call('stopReceiver');

  Future<void> startWifiDirectDiscovery() async {
    if (!_supported) throw MissingPluginException();
    await _methods.invokeMethod<void>('startDiscovery');
  }

  Future<void> stopWifiDirectDiscovery() => _call('stopDiscovery');

  /// Joins a receiver's group and returns the receiver's IP address.
  Future<String> connectWifiDirect({
    required String networkName,
    required String passphrase,
    String? deviceAddress,
  }) async {
    if (!_supported) throw MissingPluginException();
    final address = await _methods.invokeMethod<String>('connect', {
      'networkName': networkName,
      'passphrase': passphrase,
      'deviceAddress': deviceAddress,
    });
    if (address == null) {
      throw PlatformException(code: 'CONNECT_FAILED');
    }
    return address;
  }

  Future<void> disconnectWifiDirect() => _call('disconnect');

  /// Receivers found by [startWifiDirectDiscovery].
  Stream<WifiDirectPeer> get wifiDirectPeers {
    if (!_supported) return const Stream.empty();
    return _peers ??= _events
        .receiveBroadcastStream()
        .where((event) => event is Map && event['type'] == 'wifiDirectPeer')
        .map((event) {
          final map = event as Map;
          final txt = <String, String>{};
          final raw = map['txt'];
          if (raw is Map) {
            raw.forEach((key, value) {
              if (key is String && value is String) txt[key] = value;
            });
          }
          return WifiDirectPeer(
            txt: txt,
            deviceAddress: map['deviceAddress'] as String?,
          );
        })
        .asBroadcastStream();
  }

  Future<void> _call(String method) async {
    if (!_supported) return;
    try {
      await _methods.invokeMethod<void>(method);
    } catch (e) {
      debugPrint('⚠️ Nearby $method failed: $e');
    }
  }
}
