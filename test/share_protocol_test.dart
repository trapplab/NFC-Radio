import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nfc_radio/share/discovery/device_registry.dart';
import 'package:nfc_radio/share/discovery/lan_discovery.dart';
import 'package:nfc_radio/share/nearby_platform.dart';
import 'package:nfc_radio/share/protocol/frames.dart';
import 'package:nfc_radio/share/protocol/share_session.dart';
import 'package:nfc_radio/share/share_identity.dart';
import 'package:nfc_radio/share/share_summary.dart';
import 'package:path/path.dart' as p;

void main() {
  late ShareIdentity receiverIdentity;
  late ShareIdentity senderIdentity;
  late Directory dir;

  setUpAll(() {
    receiverIdentity = ShareIdentity.generate();
    senderIdentity = ShareIdentity.generate();
  });

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('share_protocol_test_');
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  const sender = PeerInfo(id: 'sender-id', alias: 'Sender', appVersion: '1.5.0');
  const receiver = PeerInfo(id: 'receiver-id', alias: 'Receiver');

  Future<({String path, ShareSummary summary, String hash})> zip(int size) async {
    final file = File(p.join(dir.path, 'share.zip'));
    await file.writeAsBytes(
      Uint8List.fromList(List<int>.generate(size, (i) => (i * 31) % 256)),
    );
    return (
      path: file.path,
      summary: ShareSummary(
        folders: const [ShareFolderInfo(name: 'Kids', songs: [0, 1, 2])],
        songCount: 3,
        tagCount: 1,
        totalBytes: size,
      ),
      hash: sha256.convert(await file.readAsBytes()).toString(),
    );
  }

  /// Runs a receiver on a TLS server socket and a sender connecting to it.
  Future<
    ({
      ShareOutcome? received,
      Object? receiverError,
      ShareOutcome? sent,
      Object? senderError,
      String? senderCode,
      String? receiverCode,
      String? senderFingerprint,
      List<int> importedBytes,
      OfferDecision? importDecision,
    })
  >
  runShare({
    required int size,
    required Future<OfferDecision> Function(IncomingOffer offer) decide,
    String? pinnedFingerprint,
    String? signedFingerprint,
    int maxBytes = 1 << 30,
  }) async {
    final share = await zip(size);
    final server = await SecureServerSocket.bind(
      InternetAddress.loopbackIPv4,
      0,
      receiverIdentity.serverContext(),
    );
    String? receiverCode;
    String? senderCode;
    String? senderFingerprint;
    var importedBytes = <int>[];
    OfferDecision? importDecision;
    final receiverDone = Completer<(ShareOutcome?, Object?)>();
    server.listen((socket) async {
      final session = ShareReceiverSession(
        socket: socket,
        me: receiver,
        ownFingerprint: receiverIdentity.fingerprint,
        maxBytes: maxBytes,
      );
      try {
        final outcome = await session.run(
          decide: (offer) {
            receiverCode = offer.verificationCode;
            senderFingerprint = offer.senderFingerprint;
            expect(offer.sender.alias, 'Sender');
            expect(offer.summary.rootFolders.single.name, 'Kids');
            return decide(offer);
          },
          importShare: (path, decision) async {
            importedBytes = await File(path).readAsBytes();
            importDecision = decision;
            return const ShareOutcome(folders: 1, songs: 3, tagsDiscarded: 1);
          },
          tempFile: File(p.join(dir.path, 'received.zip')),
        );
        receiverDone.complete((outcome, null));
      } catch (e) {
        receiverDone.complete((null, e));
      }
    });

    final expected = pinnedFingerprint ?? receiverIdentity.fingerprint;
    ShareOutcome? sent;
    Object? senderError;
    try {
      final socket = await SecureSocket.connect(
        InternetAddress.loopbackIPv4,
        server.port,
        onBadCertificate: (cert) =>
            certificateFingerprint(cert.der) == expected,
      );
      final session = ShareSenderSession(
        socket: socket,
        me: sender,
        identity: senderIdentity,
        receiverFingerprint:
            signedFingerprint ??
            certificateFingerprint(socket.peerCertificate!.der),
        zipPath: share.path,
        summary: share.summary,
        zipSha256: share.hash,
      );
      sent = await session.run(
        onAwaitingAnswer: (peer, code) {
          expect(peer.alias, 'Receiver');
          senderCode = code;
        },
      );
    } catch (e) {
      senderError = e;
    }
    final (received, receiverError) = pinnedFingerprint == null
        ? await receiverDone.future.timeout(const Duration(seconds: 10))
        : (null, null);
    await server.close();
    return (
      received: received,
      receiverError: receiverError,
      sent: sent,
      senderError: senderError,
      senderCode: senderCode,
      receiverCode: receiverCode,
      senderFingerprint: senderFingerprint,
      importedBytes: importedBytes,
      importDecision: importDecision,
    );
  }

  test('generated identity works as TLS server certificate', () {
    expect(receiverIdentity.fingerprint, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(() => receiverIdentity.serverContext(), returnsNormally);
  });

  test('transfers an accepted share and reports the outcome', () async {
    final result = await runShare(
      size: 300 * 1024 + 17,
      decide: (_) async =>
          const OfferDecision.accept(mergeIntoFolderId: 'target'),
    );
    expect(result.senderError, isNull);
    expect(result.receiverError, isNull);
    expect(result.importedBytes, hasLength(300 * 1024 + 17));
    expect(result.importedBytes[1000], (1000 * 31) % 256);
    expect(result.importDecision?.mergeIntoFolderId, 'target');
    expect(result.sent?.songs, 3);
    expect(result.sent?.tagsDiscarded, 1);
    expect(result.received?.folders, 1);
    expect(result.senderCode, matches(RegExp(r'^\d{6}$')));
    expect(result.senderCode, result.receiverCode);
    expect(result.senderFingerprint, senderIdentity.fingerprint);
    expect(File(p.join(dir.path, 'received.zip')).existsSync(), isFalse);
  });

  test('rejects a signature made for another receiver certificate', () async {
    // What a device in the middle would forward: the sender signed the
    // certificate it connected to, not the real receiver's.
    var asked = false;
    final result = await runShare(
      size: 1000,
      signedFingerprint: 'e' * 64,
      decide: (_) async {
        asked = true;
        return const OfferDecision.accept();
      },
    );
    expect(asked, isFalse);
    expect(
      (result.receiverError as ShareException).error,
      ShareError.protocol,
    );
    expect((result.senderError as ShareException).error, ShareError.protocol);
  });

  test('signatures verify only for the signing certificate and message', () {
    final message = handshakeMessage('ab' * 32, randomNonce(), randomNonce());
    final signature = senderIdentity.sign(message);
    expect(
      verifyShareSignature(senderIdentity.certificateDer, message, signature),
      senderIdentity.fingerprint,
    );
    expect(
      () => verifyShareSignature(
        receiverIdentity.certificateDer,
        message,
        signature,
      ),
      throwsFormatException,
    );
    expect(
      () => verifyShareSignature(
        senderIdentity.certificateDer,
        [...message, 0],
        signature,
      ),
      throwsFormatException,
    );
    expect(
      () => verifyShareSignature([0x30, 0x03, 0x02, 0x01], message, signature),
      throwsFormatException,
    );
  });

  test('reports a declined offer to the sender', () async {
    final result = await runShare(
      size: 1000,
      decide: (_) async => const OfferDecision.decline(),
    );
    expect(result.received, isNull);
    expect(result.receiverError, isNull);
    expect(
      (result.senderError as ShareException).error,
      ShareError.declined,
    );
    expect(result.importedBytes, isEmpty);
  });

  test('declines shares above the size limit without asking', () async {
    var asked = false;
    final result = await runShare(
      size: 2000,
      maxBytes: 1000,
      decide: (_) async {
        asked = true;
        return const OfferDecision.accept();
      },
    );
    expect(asked, isFalse);
    expect(
      (result.senderError as ShareException).error,
      ShareError.tooLarge,
    );
  });

  test('refuses a receiver with an unexpected certificate', () async {
    final result = await runShare(
      size: 1000,
      pinnedFingerprint: 'f' * 64,
      decide: (_) async => const OfferDecision.accept(),
    );
    expect(result.senderError, isA<HandshakeException>());
  });

  test('verification code depends on both nonces and the certificate', () {
    final a = randomNonce();
    final b = randomNonce();
    final code = verificationCode('ab' * 32, a, b);
    expect(code, verificationCode('ab' * 32, a, b));
    expect(
      {
        verificationCode('cd' * 32, a, b),
        verificationCode('ab' * 32, b, a),
        verificationCode('ab' * 32, a, randomNonce()),
      }.where((c) => c != code).length,
      greaterThanOrEqualTo(2),
    );
  });

  test('frame reader splits and joins chunks', () async {
    final controller = StreamController<List<int>>();
    final reader = FrameReader(controller.stream);
    final bytes = [
      ...encodeJsonFrame(FrameType.hello, {'a': 1}),
      ...encodeFrame(FrameType.data, List<int>.filled(70000, 7)),
      ...encodeJsonFrame(FrameType.done),
    ];
    for (var i = 0; i < bytes.length; i += 999) {
      controller.add(bytes.sublist(i, (i + 999).clamp(0, bytes.length)));
    }
    expect((await reader.next()).json, {'a': 1});
    final data = await reader.next();
    expect(data.type, FrameType.data);
    expect(data.payload.length, 70000);
    expect((await reader.next()).type, FrameType.done);
    await controller.close();
    await expectLater(reader.next(), throwsA(isA<ShareException>()));
  });

  test('frame reader rejects oversized frames', () async {
    final controller = StreamController<List<int>>();
    final reader = FrameReader(controller.stream);
    controller.add([0x7F, 0, 0, 0, 1]);
    await expectLater(
      reader.next(),
      throwsA(
        isA<ShareException>().having((e) => e.error, 'error', ShareError.protocol),
      ),
    );
    await controller.close();
  });

  test('LAN discovery finds a responder', () async {
    final responder = LanResponder(port: 41799);
    expect(
      await responder.start(
        () => {
          'id': 'r1',
          'alias': 'Living room',
          'fp': 'a' * 64,
          'port': 5000,
        },
      ),
      isTrue,
    );
    final discovery = LanDiscovery(
      targets: [InternetAddress.loopbackIPv4],
      port: 41799,
    );
    final found = discovery.announcements.first;
    await discovery.start();
    final announcement = await found.timeout(const Duration(seconds: 5));
    expect(announcement.id, 'r1');
    expect(announcement.alias, 'Living room');
    expect(announcement.port, 5000);
    expect(announcement.address, InternetAddress.loopbackIPv4);
    await discovery.dispose();
    await responder.stop();
  });

  test('device registry merges channels and drops stale ones', () {
    final registry = DeviceRegistry(ownId: 'me');
    final start = DateTime(2026);
    registry.addLan(
      LanAnnouncement(
        id: 'r1',
        alias: 'Phone',
        fingerprint: 'a' * 64,
        port: 1,
        address: InternetAddress.loopbackIPv4,
      ),
      now: start,
    );
    final txt = {
      'v': '1',
      'id': 'r1',
      'al': 'Other name',
      'fp': 'a' * 64,
      'pt': '2',
      'nn': 'DIRECT-NR-abc',
      'pw': 'secretpass',
    };
    registry.addWifiDirect(WifiDirectPeer(txt: txt), now: start);
    expect(
      registry.addWifiDirect(
        WifiDirectPeer(txt: {...txt, 'id': 'me'}),
        now: start,
      ),
      isFalse,
    );
    expect(
      registry.addWifiDirect(
        WifiDirectPeer(txt: {...txt, 'id': 'x', 'pw': 'short'}),
        now: start,
      ),
      isFalse,
    );

    final device = registry.devices.single;
    expect(device.alias, 'Phone');
    expect(device.lan?.port, 1);
    expect(device.wifiDirect?.port, 2);

    registry.prune(now: start.add(const Duration(seconds: 30)));
    expect(registry.devices.single.lan, isNull);
    expect(registry.devices.single.wifiDirect, isNotNull);
    registry.prune(now: start.add(const Duration(minutes: 5)));
    expect(registry.devices, isEmpty);
  });

  test('share summary previews free limits', () {
    const summary = ShareSummary(
      folders: [
        ShareFolderInfo(name: 'A', songs: [0, 1, 2, 3, 4, 5, 6, 7]),
        ShareFolderInfo(name: 'A1', songs: [8, 9], parent: 0),
        // Song 0 is also in B: it is kept through A, so it is not skipped.
        ShareFolderInfo(name: 'B', songs: [0, 10, 11]),
      ],
      songCount: 12,
      tagCount: 0,
      totalBytes: 1,
    );
    final preview = summary.preview(
      maxFolders: 2,
      maxSongsPerFolder: 6,
      existingFolderCount: 0,
    );
    expect(preview.skippedFolders, 1);
    expect(preview.skippedSongs, 2 + 2);
    expect(preview.atMost, isFalse);
    expect(
      summary
          .preview(maxFolders: 2, maxSongsPerFolder: 6, existingFolderCount: 2)
          .skippedFolders,
      3,
    );
    expect(summary.mergeable, isFalse);

    const single = ShareSummary(
      folders: [ShareFolderInfo(name: 'A', songs: [0, 1, 2, 3, 4])],
      songCount: 5,
      tagCount: 0,
      totalBytes: 1,
    );
    expect(single.mergeable, isTrue);
    final merge = single.preview(
      maxFolders: 2,
      maxSongsPerFolder: 6,
      existingFolderCount: 2,
      mergeTargetSongCount: 4,
    );
    expect(merge.skippedSongs, 3);
    expect(merge.atMost, isTrue);

    Map<String, dynamic> json(Object folder) => {
      'folders': [folder],
      'songCount': 1,
      'tagCount': 0,
      'totalBytes': 1,
    };
    expect(
      ShareSummary.fromJson(
        json({'name': 'x', 'songs': [0]}),
      ).folders.single.songCount,
      1,
    );
    expect(
      () => ShareSummary.fromJson(json({'name': 'x', 'songs': [0], 'parent': 0})),
      throwsFormatException,
    );
    expect(
      () => ShareSummary.fromJson(json({'name': 'x', 'songs': [1]})),
      throwsFormatException,
    );
  });
}
