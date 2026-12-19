import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../share_identity.dart';
import '../share_summary.dart';
import 'frames.dart';

/// Name and ID a device presents to the other side.
class PeerInfo {
  static const int maxAliasLength = 64;

  final String id;
  final String alias;
  final String? appVersion;

  const PeerInfo({required this.id, required this.alias, this.appVersion});

  Map<String, dynamic> toJson() => {
    'v': shareProtocolVersion,
    'id': id,
    'alias': alias,
    'app': appVersion,
  };

  factory PeerInfo.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final alias = json['alias'];
    if (id is! String || alias is! String || id.isEmpty || id.length > 64) {
      throw const ShareException(ShareError.protocol, 'invalid peer info');
    }
    final app = json['app'];
    return PeerInfo(
      id: id,
      alias: sanitizeAlias(alias),
      appVersion: app is String && app.length <= 32 ? app : null,
    );
  }

  static String sanitizeAlias(String alias) {
    final cleaned = alias.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '').trim();
    final value = cleaned.isEmpty ? '?' : cleaned;
    return value.length > maxAliasLength
        ? value.substring(0, maxAliasLength)
        : value;
  }
}

/// Outcome of a share, reported by the receiver to the sender.
class ShareOutcome {
  final int folders;
  final int songs;
  final String? mergedInto;
  final int duplicatesSkipped;
  final int tagsDiscarded;
  final int skippedFolders;
  final int skippedSongs;

  const ShareOutcome({
    this.folders = 0,
    this.songs = 0,
    this.mergedInto,
    this.duplicatesSkipped = 0,
    this.tagsDiscarded = 0,
    this.skippedFolders = 0,
    this.skippedSongs = 0,
  });

  Map<String, dynamic> toJson() => {
    'folders': folders,
    'songs': songs,
    'mergedInto': mergedInto,
    'duplicatesSkipped': duplicatesSkipped,
    'tagsDiscarded': tagsDiscarded,
    'skippedFolders': skippedFolders,
    'skippedSongs': skippedSongs,
  };

  factory ShareOutcome.fromJson(Map<String, dynamic> json) {
    int count(String key) {
      final value = json[key];
      return value is int && value >= 0 ? value : 0;
    }

    final merged = json['mergedInto'];
    return ShareOutcome(
      folders: count('folders'),
      songs: count('songs'),
      mergedInto: merged is String
          ? PeerInfo.sanitizeAlias(merged)
          : null,
      duplicatesSkipped: count('duplicatesSkipped'),
      tagsDiscarded: count('tagsDiscarded'),
      skippedFolders: count('skippedFolders'),
      skippedSongs: count('skippedSongs'),
    );
  }
}

/// An offer as the receiver sees it.
class IncomingOffer {
  final PeerInfo sender;
  final ShareSummary summary;
  final String verificationCode;

  /// Fingerprint of the sender's certificate, proven by its signature.
  final String senderFingerprint;

  /// The sender was remembered after an earlier share, so the code does
  /// not need to be compared.
  final bool trusted;

  /// A device with the sender's ID was remembered with another certificate.
  final bool identityChanged;

  const IncomingOffer({
    required this.sender,
    required this.summary,
    required this.verificationCode,
    required this.senderFingerprint,
    this.trusted = false,
    this.identityChanged = false,
  });

  IncomingOffer withTrust({required bool trusted, required bool identityChanged}) =>
      IncomingOffer(
        sender: sender,
        summary: summary,
        verificationCode: verificationCode,
        senderFingerprint: senderFingerprint,
        trusted: trusted,
        identityChanged: identityChanged,
      );
}

/// The receiver's answer to an [IncomingOffer].
class OfferDecision {
  final bool accepted;

  /// Existing folder to add the songs to, null for new folders.
  final String? mergeIntoFolderId;

  /// Reason sent with a refusal.
  final ShareError declineReason;

  const OfferDecision.accept({this.mergeIntoFolderId})
    : accepted = true,
      declineReason = ShareError.declined;

  const OfferDecision.decline([this.declineReason = ShareError.declined])
    : accepted = false,
      mergeIntoFolderId = null;
}

abstract class _Session {
  final Socket socket;
  final PeerInfo me;
  late final FrameReader reader = FrameReader(socket);
  bool _cancelled = false;

  _Session(this.socket, this.me);

  void send(FrameType type, [Map<String, dynamic>? json]) =>
      socket.add(encodeJsonFrame(type, json));

  /// Aborts the share; the other side is told so.
  Future<void> cancel() async {
    if (_cancelled) return;
    _cancelled = true;
    try {
      send(FrameType.cancel);
      await socket.flush().timeout(const Duration(seconds: 1));
    } catch (_) {}
    socket.destroy();
  }

  Future<Frame> expect(FrameType type, Duration timeout) async {
    final frame = await reader.next(timeout: timeout);
    if (frame.type == type) return frame;
    throw failureOf(frame);
  }

  ShareException failureOf(Frame frame) {
    switch (frame.type) {
      case FrameType.cancel:
        return const ShareException(ShareError.cancelled);
      case FrameType.error:
      case FrameType.decline:
        return ShareException(ShareError.fromName(frame.json['reason']));
      default:
        return ShareException(
          ShareError.protocol,
          'unexpected ${frame.type.name}',
        );
    }
  }

  ShareException wrap(Object error) {
    if (_cancelled) return const ShareException(ShareError.cancelled);
    if (error is ShareException) return error;
    if (error is SocketException || error is TlsException) {
      return ShareException(ShareError.closed, error.toString());
    }
    return ShareException(ShareError.protocol, error.toString());
  }

  Future<void> close() async {
    try {
      await socket.flush().timeout(const Duration(seconds: 2));
      await socket.close().timeout(const Duration(seconds: 2));
    } catch (_) {}
    socket.destroy();
    await reader.cancel();
  }

  PeerInfo readHello(Frame frame) {
    if (frame.payload.length > maxHelloLength) {
      throw const ShareException(ShareError.protocol, 'hello too large');
    }
    final json = frame.json;
    if (json['v'] != shareProtocolVersion) {
      throw const ShareException(ShareError.versionMismatch);
    }
    return PeerInfo.fromJson(json);
  }
}

/// Sends one share over an established connection.
class ShareSenderSession extends _Session {
  static const Duration handshakeTimeout = Duration(seconds: 15);

  /// Longer than the receiver's decision timeout.
  static const Duration answerTimeout = Duration(seconds: 90);
  static const Duration resultTimeout = Duration(minutes: 10);

  /// SHA-256 of the receiver's TLS certificate as seen on this connection.
  final String receiverFingerprint;
  final String zipPath;
  final ShareSummary summary;
  final String zipSha256;

  /// Signs the handshake so the receiver can recognize this device.
  final ShareIdentity identity;

  ShareSenderSession({
    required Socket socket,
    required PeerInfo me,
    required this.identity,
    required this.receiverFingerprint,
    required this.zipPath,
    required this.summary,
    required this.zipSha256,
  }) : super(socket, me);

  /// Runs the share. [onAwaitingAnswer] gets the verification code once the
  /// offer was sent, [onProgress] the bytes the receiver confirmed.
  Future<ShareOutcome> run({
    void Function(PeerInfo receiver, String code)? onAwaitingAnswer,
    void Function()? onAccepted,
    void Function(int received, int total)? onProgress,
  }) async {
    try {
      final nonce = randomNonce();
      send(FrameType.hello, {
        ...me.toJson(),
        'commit': nonceCommitment(nonce),
      });
      final helloFrame = await expect(FrameType.hello, handshakeTimeout);
      final receiver = readHello(helloFrame);
      final receiverNonce = _decodeNonce(helloFrame.json['nonce']);

      send(FrameType.offer, {
        'nonce': base64.encode(nonce),
        'cert': base64.encode(identity.certificateDer),
        'sig': base64.encode(
          identity.sign(
            handshakeMessage(receiverFingerprint, nonce, receiverNonce),
          ),
        ),
        'summary': summary.toJson(),
        'sha256': zipSha256,
      });
      onAwaitingAnswer?.call(
        receiver,
        verificationCode(receiverFingerprint, nonce, receiverNonce),
      );

      await expect(FrameType.accept, answerTimeout);
      onAccepted?.call();

      final total = await File(zipPath).length();
      ShareException? remoteFailure;
      final result = _awaitResult(total, onProgress).then<ShareOutcome?>(
        (outcome) => outcome,
        onError: (Object e) {
          remoteFailure = wrap(e);
          socket.destroy();
          return null;
        },
      );
      try {
        await socket.addStream(
          File(
            zipPath,
          ).openRead().map((chunk) => encodeFrame(FrameType.data, chunk)),
        );
        send(FrameType.done, {'sha256': zipSha256});
        await socket.flush();
      } catch (_) {
        await result.timeout(const Duration(seconds: 2), onTimeout: () => null);
        if (remoteFailure != null) throw remoteFailure!;
        rethrow;
      }
      final outcome = await result;
      if (outcome == null) throw remoteFailure!;
      return outcome;
    } catch (e) {
      throw wrap(e);
    } finally {
      await close();
    }
  }

  Future<ShareOutcome> _awaitResult(
    int total,
    void Function(int received, int total)? onProgress,
  ) async {
    final deadline = DateTime.now().add(resultTimeout);
    while (true) {
      final remaining = deadline.difference(DateTime.now());
      if (remaining.isNegative) throw const ShareException(ShareError.timeout);
      final frame = await reader.next(timeout: remaining);
      switch (frame.type) {
        case FrameType.ack:
          final received = frame.json['received'];
          if (received is int) onProgress?.call(min(received, total), total);
        case FrameType.result:
          onProgress?.call(total, total);
          return ShareOutcome.fromJson(frame.json);
        default:
          throw failureOf(frame);
      }
    }
  }
}

/// Handles one incoming connection on the receiving device.
class ShareReceiverSession extends _Session {
  static const Duration handshakeTimeout = Duration(seconds: 15);
  static const Duration decisionTimeout = Duration(seconds: 60);
  static const Duration dataTimeout = Duration(seconds: 30);
  static const int ackInterval = 512 * 1024;

  final String ownFingerprint;
  final int maxBytes;

  ShareReceiverSession({
    required Socket socket,
    required PeerInfo me,
    required this.ownFingerprint,
    this.maxBytes = 2 * 1024 * 1024 * 1024,
  }) : super(socket, me);

  /// Runs the share. Returns null if the offer was declined.
  ///
  /// [decide] shows the offer to the user; it is abandoned if the sender
  /// disconnects or after [decisionTimeout]. [importShare] imports the
  /// received ZIP. [tempFile] is where the ZIP is written; it is deleted
  /// afterwards.
  Future<ShareOutcome?> run({
    required Future<OfferDecision> Function(IncomingOffer offer) decide,
    required Future<ShareOutcome> Function(String zipPath, OfferDecision decision)
    importShare,
    required File tempFile,
    void Function()? onReceiving,
    void Function(int received, int total)? onProgress,
    void Function()? onImporting,
  }) async {
    try {
      final helloFrame = await expect(FrameType.hello, handshakeTimeout);
      final PeerInfo sender;
      try {
        sender = readHello(helloFrame);
      } on ShareException catch (e) {
        if (e.error == ShareError.versionMismatch) {
          send(FrameType.error, {'reason': e.error.name});
        }
        rethrow;
      }
      final commit = helloFrame.json['commit'];
      final nonce = randomNonce();
      send(FrameType.hello, {...me.toJson(), 'nonce': base64.encode(nonce)});

      final offerFrame = await expect(FrameType.offer, handshakeTimeout);
      final offer = offerFrame.json;
      final senderNonce = _decodeNonce(offer['nonce']);
      if (commit is! String || nonceCommitment(senderNonce) != commit) {
        throw const ShareException(ShareError.protocol, 'commitment mismatch');
      }
      final String senderFingerprint;
      try {
        final cert = offer['cert'];
        final sig = offer['sig'];
        if (cert is! String || sig is! String) {
          throw const FormatException('signature missing');
        }
        senderFingerprint = verifyShareSignature(
          base64.decode(cert),
          handshakeMessage(ownFingerprint, senderNonce, nonce),
          base64.decode(sig),
        );
      } on FormatException catch (e) {
        throw ShareException(ShareError.protocol, 'signature: ${e.message}');
      }
      final expectedHash = offer['sha256'];
      final rawSummary = offer['summary'];
      if (expectedHash is! String || rawSummary is! Map) {
        throw const ShareException(ShareError.protocol, 'invalid offer');
      }
      final ShareSummary summary;
      try {
        summary = ShareSummary.fromJson(Map<String, dynamic>.from(rawSummary));
      } on FormatException catch (e) {
        throw ShareException(ShareError.protocol, e.message);
      }
      if (summary.totalBytes > maxBytes) {
        send(FrameType.decline, {'reason': ShareError.tooLarge.name});
        return null;
      }

      final decision = await Future.any([
        decide(
          IncomingOffer(
            sender: sender,
            summary: summary,
            verificationCode: verificationCode(
              ownFingerprint,
              senderNonce,
              nonce,
            ),
            senderFingerprint: senderFingerprint,
          ),
        ),
        reader.closed.then<OfferDecision>(
          (_) => throw const ShareException(ShareError.closed),
        ),
      ]).timeout(
        decisionTimeout,
        onTimeout: () => const OfferDecision.decline(ShareError.timeout),
      );
      if (_cancelled) throw const ShareException(ShareError.cancelled);
      if (!decision.accepted) {
        send(FrameType.decline, {'reason': decision.declineReason.name});
        return null;
      }

      send(FrameType.accept);
      onReceiving?.call();
      await _receiveData(tempFile, summary.totalBytes, expectedHash, onProgress);

      onImporting?.call();
      final ShareOutcome outcome;
      try {
        outcome = await importShare(tempFile.path, decision);
      } catch (e) {
        send(FrameType.error, {'reason': ShareError.importFailed.name});
        throw ShareException(ShareError.importFailed, e.toString());
      }
      send(FrameType.result, outcome.toJson());
      return outcome;
    } catch (e) {
      final error = wrap(e);
      if (error.error == ShareError.protocol ||
          error.error == ShareError.hashMismatch ||
          error.error == ShareError.tooLarge) {
        try {
          send(FrameType.error, {'reason': error.error.name});
        } catch (_) {}
      }
      throw error;
    } finally {
      await close();
      try {
        if (await tempFile.exists()) await tempFile.delete();
      } catch (_) {}
    }
  }

  Future<void> _receiveData(
    File file,
    int total,
    String expectedHash,
    void Function(int received, int total)? onProgress,
  ) async {
    final digest = _DigestSink();
    final hasher = sha256.startChunkedConversion(digest);
    final sink = file.openWrite();
    var received = 0;
    var nextAck = ackInterval;
    try {
      while (true) {
        final frame = await reader.next(timeout: dataTimeout);
        if (frame.type == FrameType.data) {
          received += frame.payload.length;
          if (received > total) {
            throw const ShareException(ShareError.tooLarge);
          }
          hasher.add(frame.payload);
          sink.add(frame.payload);
          if (received >= nextAck) {
            nextAck = received + ackInterval;
            send(FrameType.ack, {'received': received});
            onProgress?.call(received, total);
            await sink.flush();
          }
        } else if (frame.type == FrameType.done) {
          break;
        } else {
          throw failureOf(frame);
        }
      }
    } finally {
      await sink.close();
    }
    hasher.close();
    if (received != total || digest.value.toString() != expectedHash) {
      throw const ShareException(ShareError.hashMismatch);
    }
    send(FrameType.ack, {'received': received});
    onProgress?.call(received, total);
  }
}

List<int> _decodeNonce(Object? value) {
  if (value is String) {
    try {
      final bytes = base64.decode(value);
      if (bytes.length >= 16 && bytes.length <= 64) return bytes;
    } catch (_) {}
  }
  throw const ShareException(ShareError.protocol, 'invalid nonce');
}

class _DigestSink implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}
