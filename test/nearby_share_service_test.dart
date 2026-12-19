import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:nfc_radio/share/discovery/device_registry.dart';
import 'package:nfc_radio/share/discovery/lan_discovery.dart';
import 'package:nfc_radio/share/nearby_platform.dart';
import 'package:nfc_radio/share/nearby_share_service.dart';
import 'package:nfc_radio/share/protocol/frames.dart';
import 'package:nfc_radio/share/protocol/share_session.dart';
import 'package:nfc_radio/share/share_identity.dart';
import 'package:nfc_radio/share/trusted_devices.dart';
import 'package:nfc_radio/storage/folder.dart';
import 'package:nfc_radio/storage/song.dart';
import 'package:nfc_radio/storage/storage_service.dart';
import 'package:path/path.dart' as p;

/// Android side of nearby share, recording calls. Wi-Fi Direct start calls
/// wait for [receiverGate] / [discoveryGate] to simulate a slow platform.
class FakeNearbyPlatform extends NearbyPlatform {
  final calls = <String>[];
  Completer<void>? receiverGate;
  Completer<void>? discoveryGate;
  final _peers = StreamController<WifiDirectPeer>.broadcast();

  int count(String call) => calls.where((c) => c == call).length;

  @override
  Future<NearbyCapabilities> capabilities() async => const NearbyCapabilities(
    sdkInt: 34,
    wifiDirect: true,
    deviceName: 'Test phone',
  );

  @override
  Future<void> acquireMulticastLock() async => calls.add('acquireMulticast');

  @override
  Future<void> releaseMulticastLock() async => calls.add('releaseMulticast');

  @override
  Future<int?> freeBytes(String path) async => null;

  @override
  Future<void> startWifiDirectReceiver({
    required String networkName,
    required String passphrase,
    required Map<String, String> txt,
  }) async {
    calls.add('startReceiver');
    await receiverGate?.future;
  }

  @override
  Future<void> stopWifiDirectReceiver() async => calls.add('stopReceiver');

  @override
  Future<void> startWifiDirectDiscovery() async {
    calls.add('startDiscovery');
    await discoveryGate?.future;
  }

  @override
  Future<void> stopWifiDirectDiscovery() async => calls.add('stopDiscovery');

  @override
  Future<String> connectWifiDirect({
    required String networkName,
    required String passphrase,
    String? deviceAddress,
  }) async => throw PlatformException(code: 'UNSUPPORTED');

  @override
  Future<void> disconnectWifiDirect() async => calls.add('disconnect');

  @override
  Stream<WifiDirectPeer> get wifiDirectPeers => _peers.stream;
}

Future<void> until(bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) fail('Condition not reached');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

Future<ShareOutcome> noImport(String path, OfferDecision decision) async =>
    const ShareOutcome(folders: 1, songs: 1);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory rootDir;
  var boxCounter = 0;
  var portCounter = 41900;

  setUpAll(() async {
    rootDir = await Directory.systemTemp.createTemp('nearby_service_test_');
    final supportDir = await Directory(p.join(rootDir.path, 'support')).create();
    final docsDir = await Directory(p.join(rootDir.path, 'docs')).create();
    final tempDir = await Directory(p.join(rootDir.path, 'tmp')).create();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => switch (call.method) {
            'getApplicationSupportDirectory' => supportDir.path,
            'getApplicationDocumentsDirectory' => docsDir.path,
            'getTemporaryDirectory' => tempDir.path,
            _ => null,
          },
        );
    await StorageService.instance.initialize();
  });

  tearDownAll(() async {
    await Hive.close();
    await rootDir.delete(recursive: true);
  });

  /// A service with its own identity box and discovery port.
  NearbyShareService createService(
    FakeNearbyPlatform platform, {
    Duration minConnectionInterval = Duration.zero,
    int maxAbortedHandshakes = 10,
  }) => NearbyShareService(
    platform: platform,
    boxName: 'nearby_share_test_${boxCounter++}',
    discoveryPort: portCounter++,
    minConnectionInterval: minConnectionInterval,
    maxAbortedHandshakes: maxAbortedHandshakes,
  );

  test('stopping while the receiver starts undoes everything', () async {
    final platform = FakeNearbyPlatform()..receiverGate = Completer<void>();
    final service = createService(platform);
    final discoveryPort = portCounter - 1;

    final start = service.startReceiving(
      importer: noImport,
      wifiDirectAllowed: true,
    );
    await until(() => platform.calls.contains('startReceiver'));
    final serverPort = service.serverPort!;

    // The Receive screen is closed while Wi-Fi Direct is still starting.
    final stop = service.stopReceiving();
    platform.receiverGate!.complete();
    await start;
    await stop;

    expect(
      platform.calls.indexOf('stopReceiver'),
      greaterThan(platform.calls.indexOf('startReceiver')),
    );
    expect(platform.count('acquireMulticast'), 1);
    expect(platform.count('releaseMulticast'), 1);
    expect(service.receiveStatus, ReceiveStatus.off);
    expect(service.wifiDirectReceive, WifiDirectState.off);
    expect(service.isServing, isFalse);
    await expectLater(
      Socket.connect(InternetAddress.loopbackIPv4, serverPort),
      throwsA(isA<SocketException>()),
    );

    final discovery = LanDiscovery(
      targets: [InternetAddress.loopbackIPv4],
      port: discoveryPort,
    );
    final answers = <LanAnnouncement>[];
    final subscription = discovery.announcements.listen(answers.add);
    await discovery.start();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(answers, isEmpty);
    await subscription.cancel();
    await discovery.dispose();
    service.dispose();
  });

  test('start after stop makes the device visible again', () async {
    final platform = FakeNearbyPlatform();
    final service = createService(platform);
    unawaited(
      service.startReceiving(importer: noImport, wifiDirectAllowed: true),
    );
    unawaited(service.stopReceiving());
    await service.startReceiving(importer: noImport, wifiDirectAllowed: true);

    expect(service.receiveStatus, ReceiveStatus.visible);
    expect(service.isServing, isTrue);
    expect(service.wifiDirectReceive, WifiDirectState.active);
    await service.stopReceiving();
    expect(platform.count('acquireMulticast'), platform.count('releaseMulticast'));
    expect(platform.count('startReceiver'), platform.count('stopReceiver'));
    service.dispose();
  });

  test('stopping while discovery starts stops all discovery', () async {
    final platform = FakeNearbyPlatform()..discoveryGate = Completer<void>();
    final service = createService(platform);

    final start = service.startDiscovery(wifiDirectAllowed: true);
    await until(() => platform.calls.contains('startDiscovery'));

    // The device list is closed while Wi-Fi Direct discovery is starting.
    final stop = service.stopDiscovery();
    platform.discoveryGate!.complete();
    await start;
    await stop;

    expect(
      platform.calls.indexOf('stopDiscovery'),
      greaterThan(platform.calls.indexOf('startDiscovery')),
    );
    expect(platform.count('acquireMulticast'), 1);
    expect(platform.count('releaseMulticast'), 1);
    expect(service.discovering, isFalse);
    expect(service.wifiDirectDiscovery, WifiDirectState.off);
    service.dispose();
  });

  group('receiver rate limit', () {
    /// Connects, sends a HELLO and returns the receiver's first frame
    /// without ever sending an offer, like a device guessing codes.
    Future<Frame> abortedHandshake(int port) async {
      final socket = await SecureSocket.connect(
        InternetAddress.loopbackIPv4,
        port,
        onBadCertificate: (_) => true,
      );
      final reader = FrameReader(socket);
      socket.add(
        encodeJsonFrame(FrameType.hello, {
          ...const PeerInfo(id: 'attacker', alias: 'Attacker').toJson(),
          'commit': nonceCommitment(randomNonce()),
        }),
      );
      final frame = await reader.next(timeout: const Duration(seconds: 5));
      socket.destroy();
      await reader.cancel();
      return frame;
    }

    test('rejects connections that come too fast', () async {
      final service = createService(
        FakeNearbyPlatform(),
        minConnectionInterval: const Duration(milliseconds: 400),
      );
      await service.startReceiving(importer: noImport, wifiDirectAllowed: false);
      final port = service.serverPort!;

      expect((await abortedHandshake(port)).type, FrameType.hello);
      // A rejected connection gets "busy" right away, without a HELLO.
      final socket = await SecureSocket.connect(
        InternetAddress.loopbackIPv4,
        port,
        onBadCertificate: (_) => true,
      );
      final reader = FrameReader(socket);
      final rejected = await reader.next(timeout: const Duration(seconds: 5));
      socket.destroy();
      await reader.cancel();
      expect(rejected.type, FrameType.error);
      expect(rejected.json['reason'], 'busy');

      await Future<void>.delayed(const Duration(milliseconds: 450));
      expect((await abortedHandshake(port)).type, FrameType.hello);
      expect(service.isServing, isTrue);
      await service.stopReceiving();
      service.dispose();
    });

    test('hides the device after too many aborted handshakes', () async {
      final service = createService(
        FakeNearbyPlatform(),
        minConnectionInterval: const Duration(milliseconds: 50),
        maxAbortedHandshakes: 3,
      );
      await service.startReceiving(importer: noImport, wifiDirectAllowed: false);
      final port = service.serverPort!;

      for (var i = 0; i < 3; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect((await abortedHandshake(port)).type, FrameType.hello);
      }
      await until(() => service.receiveStatus == ReceiveStatus.off);
      expect(service.visibilityExpired, isTrue);
      expect(service.isServing, isFalse);
      service.dispose();
    });
  });

  test('remembers devices after a share and skips the code check next time', () async {
    final storage = StorageService.instance;
    await storage.clearAllData();
    final audio = File(p.join(rootDir.path, 'support', 'audio', 'song.mp3'));
    await audio.create(recursive: true);
    await audio.writeAsBytes(List<int>.filled(2048, 7));
    await storage.saveSong(Song(id: 's1', title: 'Song', filePath: audio.path));
    await storage.saveFolder(Folder(id: 'f1', name: 'Kids', songIds: ['s1']));

    final receiver = createService(FakeNearbyPlatform());
    final sender = createService(FakeNearbyPlatform());
    final offers = <IncomingOffer>[];
    receiver.addListener(() {
      final offer = receiver.pendingOffer;
      if (receiver.receiveStatus == ReceiveStatus.offerPending &&
          offer != null &&
          !offers.contains(offer)) {
        offers.add(offer);
        receiver.answerOffer(const OfferDecision.accept());
      }
    });
    await receiver.startReceiving(importer: noImport, wifiDirectAllowed: false);
    await sender.ensureReady();
    final receiverIdentity = receiver.identity!;
    final device = NearbyDevice(
      id: receiverIdentity.deviceId,
      alias: 'Receiver',
      lan: LanEndpoint(
        address: InternetAddress.loopbackIPv4,
        port: receiver.serverPort!,
        fingerprint: receiverIdentity.fingerprint,
        seen: DateTime.now(),
      ),
    );
    expect(sender.isTrusted(device), isFalse);

    Future<void> send() async {
      await sender.send(
        device,
        const ShareSelection(folderIds: {'f1'}),
        looseSongsFolderName: 'Shared',
      );
      expect(sender.sendStatus, SendStatus.done, reason: '${sender.sendError}');
    }

    await send();
    expect(offers.single.trusted, isFalse);
    expect(sender.sendTrusted, isFalse);
    expect(sender.sendCode, offers.single.verificationCode);
    expect(offers.single.senderFingerprint, sender.identity!.fingerprint);
    expect(sender.isTrusted(device), isTrue);
    expect(
      receiver.trustedDevices.single.fingerprint,
      sender.identity!.fingerprint,
    );
    expect(
      sender.trustedDevices.single.fingerprint,
      receiverIdentity.fingerprint,
    );

    sender.resetSend();
    receiver.dismissReceiveResult();
    await send();
    expect(offers, hasLength(2));
    expect(offers.last.trusted, isTrue);
    expect(sender.sendTrusted, isTrue);

    await sender.forgetTrusted(receiverIdentity.fingerprint);
    expect(sender.isTrusted(device), isFalse);

    await receiver.stopReceiving();
    receiver.dispose();
    sender.dispose();
  });

  test('trusted devices detect a changed identity', () async {
    final trusted = await TrustedDevices.open('nearby_share_test_trust');
    await trusted.remember(id: 'phone', alias: 'Phone', fingerprint: 'a' * 64);
    expect(trusted.isTrusted('a' * 64), isTrue);
    expect(trusted.identityChanged('phone', 'a' * 64), isFalse);
    expect(trusted.identityChanged('phone', 'b' * 64), isTrue);
    expect(trusted.identityChanged('other', 'b' * 64), isFalse);

    await trusted.remember(id: 'phone', alias: 'Phone', fingerprint: 'b' * 64);
    expect(trusted.all.single.fingerprint, 'b' * 64);

    final reopened = await TrustedDevices.open('nearby_share_test_trust');
    expect(reopened.isTrusted('b' * 64), isTrue);
    await reopened.forget('b' * 64);
    expect(reopened.all, isEmpty);
  });

  test('identity loads again with the same fingerprint and signs', () async {
    final first = await ShareIdentity.load(boxName: 'nearby_share_test_id');
    final second = await ShareIdentity.load(boxName: 'nearby_share_test_id');
    expect(second.fingerprint, first.fingerprint);
    final message = [1, 2, 3];
    expect(
      verifyShareSignature(second.certificateDer, message, second.sign(message)),
      first.fingerprint,
    );
  });
}
