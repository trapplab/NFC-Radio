import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../protocol/frames.dart';

/// UDP port receivers listen on for discovery queries.
const int lanDiscoveryPort = 41717;

/// Link-local multicast group used for discovery queries.
final InternetAddress lanMulticastGroup = InternetAddress('224.0.0.169');

const String _appTag = 'nfc_radio_share';
const int _maxDatagram = 2048;

/// A receiver's answer to a discovery query.
class LanAnnouncement {
  final String id;
  final String alias;
  final String fingerprint;
  final int port;
  final String? appVersion;
  final InternetAddress address;

  const LanAnnouncement({
    required this.id,
    required this.alias,
    required this.fingerprint,
    required this.port,
    required this.address,
    this.appVersion,
  });

  static LanAnnouncement? parse(Datagram datagram) {
    if (datagram.data.length > _maxDatagram) return null;
    try {
      final json = jsonDecode(utf8.decode(datagram.data));
      if (json is! Map ||
          json['app'] != _appTag ||
          json['type'] != 'announce' ||
          json['v'] != shareProtocolVersion) {
        return null;
      }
      final id = json['id'];
      final alias = json['alias'];
      final fp = json['fp'];
      final port = json['port'];
      if (id is! String ||
          alias is! String ||
          fp is! String ||
          port is! int ||
          port <= 0 ||
          port > 65535 ||
          !RegExp(r'^[0-9a-f]{64}$').hasMatch(fp)) {
        return null;
      }
      final app = json['appVersion'];
      return LanAnnouncement(
        id: id,
        alias: alias,
        fingerprint: fp,
        port: port,
        address: datagram.address,
        appVersion: app is String ? app : null,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Receiver side: answers discovery queries while the device is visible.
class LanResponder {
  final int port;
  RawDatagramSocket? _socket;

  LanResponder({this.port = lanDiscoveryPort});

  DateTime _windowStart = DateTime.now();
  int _answersInWindow = 0;

  /// Starts answering with [announcement]; returns false if the discovery
  /// port could not be opened.
  Future<bool> start(Map<String, dynamic> Function() announcement) async {
    await stop();
    try {
      final socket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        port,
        reuseAddress: true,
      );
      try {
        socket.joinMulticast(lanMulticastGroup);
      } catch (e) {
        debugPrint('⚠️ Share: joining multicast group failed: $e');
      }
      socket.listen((event) {
        if (event != RawSocketEvent.read) return;
        final datagram = socket.receive();
        if (datagram == null || !_isQuery(datagram) || !_allowAnswer()) return;
        final reply = utf8.encode(
          jsonEncode({
            'app': _appTag,
            'type': 'announce',
            'v': shareProtocolVersion,
            ...announcement(),
          }),
        );
        try {
          socket.send(reply, datagram.address, datagram.port);
        } catch (e) {
          debugPrint('⚠️ Share: discovery reply failed: $e');
        }
      });
      _socket = socket;
      return true;
    } catch (e) {
      debugPrint('⚠️ Share: discovery port unavailable: $e');
      return false;
    }
  }

  bool _isQuery(Datagram datagram) {
    if (datagram.data.length > _maxDatagram) return false;
    try {
      final json = jsonDecode(utf8.decode(datagram.data));
      return json is Map && json['app'] == _appTag && json['type'] == 'query';
    } catch (_) {
      return false;
    }
  }

  bool _allowAnswer() {
    final now = DateTime.now();
    if (now.difference(_windowStart) > const Duration(seconds: 1)) {
      _windowStart = now;
      _answersInWindow = 0;
    }
    return ++_answersInWindow <= 20;
  }

  Future<void> stop() async {
    _socket?.close();
    _socket = null;
  }
}

/// Sender side: asks for receivers in the local network.
class LanDiscovery {
  static const Duration queryInterval = Duration(seconds: 2);

  /// Overrides the address queries are sent to (tests use loopback).
  final List<InternetAddress>? targets;
  final int port;

  RawDatagramSocket? _socket;
  Timer? _timer;
  final _controller = StreamController<LanAnnouncement>.broadcast();

  LanDiscovery({this.targets, this.port = lanDiscoveryPort});

  Stream<LanAnnouncement> get announcements => _controller.stream;

  Future<void> start() async {
    await stop();
    try {
      final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      socket.broadcastEnabled = true;
      socket.listen((event) {
        if (event != RawSocketEvent.read) return;
        final datagram = socket.receive();
        if (datagram == null) return;
        final announcement = LanAnnouncement.parse(datagram);
        if (announcement != null) _controller.add(announcement);
      });
      _socket = socket;
      _query();
      _timer = Timer.periodic(queryInterval, (_) => _query());
    } catch (e) {
      debugPrint('⚠️ Share: LAN discovery failed: $e');
    }
  }

  void _query() {
    final socket = _socket;
    if (socket == null) return;
    final query = utf8.encode(
      jsonEncode({'app': _appTag, 'type': 'query', 'v': shareProtocolVersion}),
    );
    for (final target
        in targets ??
            [lanMulticastGroup, InternetAddress('255.255.255.255')]) {
      try {
        socket.send(query, target, port);
      } catch (e) {
        debugPrint('⚠️ Share: discovery query to ${target.address} failed: $e');
      }
    }
  }

  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    _socket?.close();
    _socket = null;
  }

  Future<void> dispose() async {
    await stop();
    await _controller.close();
  }
}
