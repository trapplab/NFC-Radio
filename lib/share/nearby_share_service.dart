import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../services/backup_service.dart';
import 'discovery/device_registry.dart';
import 'discovery/lan_discovery.dart';
import 'nearby_platform.dart';
import 'protocol/frames.dart';
import 'protocol/share_session.dart';
import 'share_identity.dart';
import 'share_summary.dart';
import 'trusted_devices.dart';

enum ReceiveStatus {
  off,
  starting,
  visible,
  offerPending,
  receiving,
  importing,
  done,
  failed,
}

enum SendStatus {
  idle,
  preparing,
  connecting,
  awaitingAnswer,
  sending,
  done,
  failed,
}

/// State of the Wi-Fi Direct part on this device.
enum WifiDirectState { off, active, unsupported, noPermission, failed }

enum LinkType { lan, wifiDirect }

/// What to send.
class ShareSelection {
  /// Whole folders (with their subfolders).
  final Set<String> folderIds;

  /// Single songs outside these folders.
  final List<String> songIds;

  const ShareSelection({this.folderIds = const {}, this.songIds = const []});

  bool get isEmpty => folderIds.isEmpty && songIds.isEmpty;
}

/// Imports a received share; provided by the UI so it can apply limits and
/// reload the providers.
typedef ShareImporter =
    Future<ShareOutcome> Function(String zipPath, OfferDecision decision);

/// Coordinates sending and receiving folders to/from nearby devices.
class NearbyShareService extends ChangeNotifier {
  static const String _aliasKey = 'alias';
  static const Duration visibilityTimeout = Duration(minutes: 5);
  static const Duration connectTimeout = Duration(seconds: 8);

  /// Space needed per byte of a share: the ZIP plus its extracted audio.
  static const double _spaceFactor = 2.2;

  final NearbyPlatform platform;
  final BackupService backup;

  /// Hive box with identity, device name and trusted devices.
  final String boxName;

  /// At most one new connection per this interval is handled.
  final Duration minConnectionInterval;

  /// Visibility ends after this many connections that closed before an
  /// offer reached the user. Each such connection lets a device in the
  /// middle test one guess of the verification code.
  final int maxAbortedHandshakes;

  NearbyShareService({
    NearbyPlatform? platform,
    BackupService? backup,
    this.boxName = nearbyShareBoxName,
    int discoveryPort = lanDiscoveryPort,
    this.minConnectionInterval = const Duration(seconds: 1),
    this.maxAbortedHandshakes = 10,
  }) : platform = platform ?? NearbyPlatform.instance,
       backup = backup ?? BackupService.instance,
       _responder = LanResponder(port: discoveryPort),
       _lanDiscovery = LanDiscovery(port: discoveryPort);

  ShareIdentity? _identity;
  TrustedDevices? _trusted;
  String _alias = '';
  NearbyCapabilities _capabilities = const NearbyCapabilities();
  Future<void>? _ready;

  String get alias => _alias;
  NearbyCapabilities get capabilities => _capabilities;
  ShareIdentity? get identity => _identity;

  /// Devices shared with before, most recent first. Empty until
  /// [ensureReady] completed.
  List<TrustedDevice> get trustedDevices => _trusted?.all ?? const [];

  /// Whether [device] was remembered after an earlier share.
  bool isTrusted(NearbyDevice device) {
    final trusted = _trusted;
    if (trusted == null) return false;
    final fingerprint = device.lan?.fingerprint ?? device.wifiDirect?.fingerprint;
    return fingerprint != null && trusted.isTrusted(fingerprint);
  }

  Future<void> forgetTrusted(String fingerprint) async {
    await _trusted?.forget(fingerprint);
    notifyListeners();
  }

  /// Loads identity, device name and capabilities.
  Future<void> ensureReady() => _ready ??= _load().catchError((Object e) {
    _ready = null;
    throw e;
  });

  Future<void> _load() async {
    _capabilities = await platform.capabilities();
    _identity = await ShareIdentity.load(boxName: boxName);
    _trusted = await TrustedDevices.open(boxName);
    final box = await Hive.openBox<dynamic>(boxName);
    final stored = box.get(_aliasKey);
    _alias = stored is String && stored.trim().isNotEmpty
        ? stored
        : PeerInfo.sanitizeAlias(_capabilities.deviceName ?? 'NFC Radio');
    notifyListeners();
  }

  Future<void> refreshCapabilities() async {
    _capabilities = await platform.capabilities();
    notifyListeners();
  }

  Future<void> setAlias(String value) async {
    final alias = PeerInfo.sanitizeAlias(value);
    _alias = alias;
    final box = await Hive.openBox<dynamic>(boxName);
    await box.put(_aliasKey, alias);
    notifyListeners();
    await _serialize(() => _receiveQueue, (next) => _receiveQueue = next, () async {
      if (_receiveWanted && _wifiDirectReceive == WifiDirectState.active) {
        await _startWifiDirectReceiver();
      }
    });
  }

  PeerInfo _me(String? appVersion) => PeerInfo(
    id: _identity!.deviceId,
    alias: _alias,
    appVersion: appVersion,
  );

  int _multicastUsers = 0;

  Future<void> _acquireMulticast() async {
    if (_multicastUsers++ == 0) await platform.acquireMulticastLock();
  }

  Future<void> _releaseMulticast() async {
    if (_multicastUsers == 0) return;
    if (--_multicastUsers == 0) await platform.releaseMulticastLock();
  }

  // ========== RECEIVING ==========

  ReceiveStatus _receiveStatus = ReceiveStatus.off;
  WifiDirectState _wifiDirectReceive = WifiDirectState.off;
  bool _lanVisible = false;
  bool _receiveWanted = false;
  bool _visibilityExpired = false;
  IncomingOffer? _pendingOffer;
  Completer<OfferDecision>? _decision;
  int _received = 0;
  int _receiveTotal = 0;
  ShareOutcome? _receiveOutcome;
  ShareError? _receiveError;
  SecureServerSocket? _server;
  final LanResponder _responder;
  ShareReceiverSession? _receiveSession;
  ShareImporter? _importer;
  String? _appVersion;
  Timer? _visibilityTimer;

  ReceiveStatus get receiveStatus => _receiveStatus;

  /// Whether incoming connections are accepted.
  bool get isServing => _server != null && _receiveWanted;

  /// Port of the TLS server while receiving.
  @visibleForTesting
  int? get serverPort => _server?.port;
  WifiDirectState get wifiDirectReceive => _wifiDirectReceive;
  bool get lanVisible => _lanVisible;
  bool get visibilityExpired => _visibilityExpired;
  IncomingOffer? get pendingOffer => _pendingOffer;
  int get received => _received;
  int get receiveTotal => _receiveTotal;
  ShareOutcome? get receiveOutcome => _receiveOutcome;
  ShareError? get receiveError => _receiveError;

  /// Makes this device visible until [stopReceiving] or
  /// [visibilityTimeout] without an offer.
  Future<void> startReceiving({
    required ShareImporter importer,
    required bool wifiDirectAllowed,
    String? appVersion,
  }) {
    _receiveWanted = true;
    return _serialize(
      () => _receiveQueue,
      (next) => _receiveQueue = next,
      () => _startReceiving(importer, wifiDirectAllowed, appVersion),
    );
  }

  Future<void> _receiveQueue = Future<void>.value();

  /// Runs [op] after all operations queued before it, so a stop always runs
  /// after an earlier start has finished and can undo all of it.
  Future<void> _serialize(
    Future<void> Function() current,
    void Function(Future<void> next) setQueue,
    Future<void> Function() op,
  ) {
    final next = current().then((_) => op()).catchError((Object e) {
      debugPrint('⚠️ Share: $e');
    });
    setQueue(next);
    return next;
  }

  Future<void> _startReceiving(
    ShareImporter importer,
    bool wifiDirectAllowed,
    String? appVersion,
  ) async {
    if (!_receiveWanted) return;
    _importer = importer;
    _appVersion = appVersion;
    _visibilityExpired = false;
    _abortedHandshakes = 0;
    _lastConnection = null;
    _setReceive(ReceiveStatus.starting);
    try {
      await ensureReady();
      if (_server == null) {
        final server = await SecureServerSocket.bind(
          InternetAddress.anyIPv4,
          0,
          _identity!.serverContext(),
        );
        server.listen(
          _onConnection,
          onError: (Object e) => debugPrint('⚠️ Share: TLS handshake failed: $e'),
        );
        _server = server;
      }
      if (!_receiveWanted) return;

      await _acquireMulticast();
      _lanVisible = await _responder.start(
        () => {
          'id': _identity!.deviceId,
          'alias': _alias,
          'fp': _identity!.fingerprint,
          'port': _server!.port,
          'appVersion': _appVersion,
        },
      );

      if (!wifiDirectAllowed) {
        _wifiDirectReceive = _capabilities.wifiDirect
            ? WifiDirectState.noPermission
            : WifiDirectState.unsupported;
      } else {
        await _startWifiDirectReceiver();
      }
      if (!_receiveWanted) return;
      _setReceive(ReceiveStatus.visible);
      _restartVisibilityTimer();
    } catch (e) {
      debugPrint('❌ Share: starting receiver failed: $e');
      _receiveError = ShareError.connectFailed;
      _setReceive(ReceiveStatus.failed);
    }
  }

  Future<void> _startWifiDirectReceiver() async {
    if (!_capabilities.wifiDirect) {
      _wifiDirectReceive = WifiDirectState.unsupported;
      return;
    }
    final random = Random.secure();
    String token(int length) {
      const chars = 'abcdefghijkmnpqrstuvwxyz23456789';
      return List.generate(
        length,
        (_) => chars[random.nextInt(chars.length)],
      ).join();
    }

    final networkName = 'DIRECT-NR-${token(6)}';
    final passphrase = token(16);
    try {
      await platform.startWifiDirectReceiver(
        networkName: networkName,
        passphrase: passphrase,
        txt: {
          'v': '$shareProtocolVersion',
          'id': _identity!.deviceId,
          'al': _alias.length > 32 ? _alias.substring(0, 32) : _alias,
          'fp': _identity!.fingerprint,
          'pt': '${_server!.port}',
          'nn': networkName,
          'pw': passphrase,
          'app': _appVersion ?? '',
        },
      );
      _wifiDirectReceive = WifiDirectState.active;
    } on PlatformException catch (e) {
      debugPrint('⚠️ Share: Wi-Fi Direct receiver failed: $e');
      _wifiDirectReceive = switch (e.code) {
        'PERMISSION' => WifiDirectState.noPermission,
        'UNSUPPORTED' => WifiDirectState.unsupported,
        _ => WifiDirectState.failed,
      };
    } on MissingPluginException {
      _wifiDirectReceive = WifiDirectState.unsupported;
    }
    notifyListeners();
  }

  void _restartVisibilityTimer() {
    _visibilityTimer?.cancel();
    _visibilityTimer = Timer(visibilityTimeout, () {
      if (_receiveStatus == ReceiveStatus.visible ||
          _receiveStatus == ReceiveStatus.done ||
          _receiveStatus == ReceiveStatus.failed) {
        _visibilityExpired = true;
        stopReceiving();
      } else {
        _restartVisibilityTimer();
      }
    });
  }

  Future<void> stopReceiving() {
    _receiveWanted = false;
    _visibilityTimer?.cancel();
    answerOffer(const OfferDecision.decline());
    return _serialize(
      () => _receiveQueue,
      (next) => _receiveQueue = next,
      _stopReceiving,
    );
  }

  Future<void> _stopReceiving() async {
    _visibilityTimer?.cancel();
    answerOffer(const OfferDecision.decline());
    _pendingOffer = null;
    await _receiveSession?.cancel();
    _receiveSession = null;
    await _responder.stop();
    if (_lanVisible) await _releaseMulticast();
    _lanVisible = false;
    await _server?.close();
    _server = null;
    if (_wifiDirectReceive == WifiDirectState.active) {
      await platform.stopWifiDirectReceiver();
    }
    _wifiDirectReceive = WifiDirectState.off;
    _importer = null;
    _setReceive(ReceiveStatus.off);
  }

  /// Answer for the [pendingOffer].
  void answerOffer(OfferDecision decision) {
    final completer = _decision;
    _decision = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete(decision);
    }
  }

  /// Back to "visible" after a finished or failed share.
  void dismissReceiveResult() {
    if (_receiveStatus == ReceiveStatus.done ||
        _receiveStatus == ReceiveStatus.failed) {
      _receiveOutcome = null;
      _receiveError = null;
      _setReceive(_receiveWanted ? ReceiveStatus.visible : ReceiveStatus.off);
    }
  }

  void _setReceive(ReceiveStatus status) {
    _receiveStatus = status;
    notifyListeners();
  }

  DateTime? _lastConnection;
  int _abortedHandshakes = 0;

  Future<void> _onConnection(SecureSocket socket) async {
    final now = DateTime.now();
    final tooSoon =
        _lastConnection != null &&
        now.difference(_lastConnection!) < minConnectionInterval;
    if (tooSoon ||
        !_receiveWanted ||
        _receiveSession != null ||
        _importer == null) {
      try {
        socket.add(encodeJsonFrame(FrameType.error, {'reason': 'busy'}));
        await socket.flush().timeout(const Duration(seconds: 1));
      } catch (_) {}
      socket.destroy();
      return;
    }
    _lastConnection = now;
    final importer = _importer!;
    final session = ShareReceiverSession(
      socket: socket,
      me: _me(_appVersion),
      ownFingerprint: _identity!.fingerprint,
    );
    _receiveSession = session;
    _receiveOutcome = null;
    _receiveError = null;
    _received = 0;
    _receiveTotal = 0;
    _restartVisibilityTimer();

    final tempDir = await getTemporaryDirectory();
    final tempFile = File(
      p.join(
        tempDir.path,
        'nfc_radio_received_${DateTime.now().millisecondsSinceEpoch}.zip',
      ),
    );
    IncomingOffer? offered;
    try {
      final outcome = await session.run(
        decide: (offer) {
          offered = offer;
          _abortedHandshakes = 0;
          return _decide(offer, tempDir.path);
        },
        importShare: importer,
        tempFile: tempFile,
        onReceiving: () => _setReceive(ReceiveStatus.receiving),
        onProgress: (received, total) {
          _received = received;
          _receiveTotal = total;
          notifyListeners();
        },
        onImporting: () => _setReceive(ReceiveStatus.importing),
      );
      if (identical(_receiveSession, session)) {
        _pendingOffer = null;
        if (outcome != null) {
          final sender = offered!;
          await _trusted?.remember(
            id: sender.sender.id,
            alias: sender.sender.alias,
            fingerprint: sender.senderFingerprint,
          );
          _receiveOutcome = outcome;
          _setReceive(ReceiveStatus.done);
        } else {
          _setReceive(ReceiveStatus.visible);
        }
      }
    } on ShareException catch (e) {
      debugPrint('⚠️ Share: receiving failed: $e');
      if (offered == null && ++_abortedHandshakes >= maxAbortedHandshakes) {
        debugPrint('⚠️ Share: too many aborted handshakes, hiding device');
        _abortedHandshakes = 0;
        if (identical(_receiveSession, session)) _receiveSession = null;
        _visibilityExpired = true;
        await stopReceiving();
        return;
      }
      if (identical(_receiveSession, session) && _receiveWanted) {
        _pendingOffer = null;
        _decision = null;
        final beforeAnswer = _receiveStatus == ReceiveStatus.offerPending ||
            _receiveStatus == ReceiveStatus.visible;
        if (beforeAnswer && e.error != ShareError.versionMismatch) {
          _setReceive(ReceiveStatus.visible);
        } else {
          _receiveError = e.error;
          _setReceive(ReceiveStatus.failed);
        }
      }
    } finally {
      if (identical(_receiveSession, session)) _receiveSession = null;
      if (_receiveWanted) _restartVisibilityTimer();
    }
  }

  Future<OfferDecision> _decide(IncomingOffer offer, String tempPath) async {
    final free = await platform.freeBytes(tempPath);
    if (free != null && free < offer.summary.totalBytes * _spaceFactor) {
      return const OfferDecision.decline(ShareError.noSpace);
    }
    final completer = Completer<OfferDecision>();
    _decision = completer;
    final trusted = _trusted;
    _pendingOffer = trusted == null
        ? offer
        : offer.withTrust(
            trusted: trusted.isTrusted(offer.senderFingerprint),
            identityChanged: trusted.identityChanged(
              offer.sender.id,
              offer.senderFingerprint,
            ),
          );
    _receiveTotal = offer.summary.totalBytes;
    _setReceive(ReceiveStatus.offerPending);
    return completer.future;
  }

  // ========== SENDING ==========

  final LanDiscovery _lanDiscovery;
  DeviceRegistry? _registry;
  StreamSubscription<LanAnnouncement>? _lanSubscription;
  StreamSubscription<WifiDirectPeer>? _wifiDirectSubscription;
  Timer? _pruneTimer;
  bool _discoveryWanted = false;
  bool _wifiDirectAllowed = false;
  WifiDirectState _wifiDirectDiscovery = WifiDirectState.off;

  SendStatus _sendStatus = SendStatus.idle;
  NearbyDevice? _sendTarget;
  String? _sendCode;
  LinkType? _sendLink;
  int _sent = 0;
  int _sendTotal = 0;
  ShareOutcome? _sendOutcome;
  ShareError? _sendError;
  ShareSenderSession? _sendSession;
  bool _sendCancelled = false;
  bool _sendTrusted = false;
  bool _sendIdentityChanged = false;

  List<NearbyDevice> get devices => _registry?.devices ?? const [];
  bool get discovering => _discoveryWanted;
  WifiDirectState get wifiDirectDiscovery => _wifiDirectDiscovery;
  SendStatus get sendStatus => _sendStatus;
  NearbyDevice? get sendTarget => _sendTarget;
  String? get sendCode => _sendCode;

  /// The receiver was remembered after an earlier share; [sendCode] does not
  /// need to be compared.
  bool get sendTrusted => _sendTrusted;

  /// A device with the receiver's ID was remembered with another
  /// certificate.
  bool get sendIdentityChanged => _sendIdentityChanged;
  LinkType? get sendLink => _sendLink;
  int get sent => _sent;
  int get sendTotal => _sendTotal;
  ShareOutcome? get sendOutcome => _sendOutcome;
  ShareError? get sendError => _sendError;

  Future<void> _discoveryQueue = Future<void>.value();

  Future<void> startDiscovery({required bool wifiDirectAllowed}) {
    _discoveryWanted = true;
    return _serialize(
      () => _discoveryQueue,
      (next) => _discoveryQueue = next,
      () => _startDiscovery(wifiDirectAllowed),
    );
  }

  Future<void> _startDiscovery(bool wifiDirectAllowed) async {
    await ensureReady();
    if (!_discoveryWanted) return;
    _wifiDirectAllowed = wifiDirectAllowed;
    final registry = _registry ??= DeviceRegistry(ownId: _identity!.deviceId);

    if (_lanSubscription == null) {
      await _acquireMulticast();
      _lanSubscription = _lanDiscovery.announcements.listen((announcement) {
        registry.addLan(announcement);
        notifyListeners();
      });
      await _lanDiscovery.start();
    }

    await _startWifiDirectDiscovery();
    _pruneTimer ??= Timer.periodic(const Duration(seconds: 2), (_) {
      if (registry.prune()) notifyListeners();
    });
    notifyListeners();
  }

  Future<void> _startWifiDirectDiscovery() async {
    if (!_capabilities.wifiDirect) {
      _wifiDirectDiscovery = WifiDirectState.unsupported;
      return;
    }
    if (!_wifiDirectAllowed) {
      _wifiDirectDiscovery = WifiDirectState.noPermission;
      return;
    }
    _wifiDirectSubscription ??= platform.wifiDirectPeers.listen((peer) {
      _registry?.addWifiDirect(peer);
      notifyListeners();
    });
    try {
      await platform.startWifiDirectDiscovery();
      _wifiDirectDiscovery = WifiDirectState.active;
    } on PlatformException catch (e) {
      debugPrint('⚠️ Share: Wi-Fi Direct discovery failed: $e');
      _wifiDirectDiscovery = e.code == 'PERMISSION'
          ? WifiDirectState.noPermission
          : WifiDirectState.failed;
    } on MissingPluginException {
      _wifiDirectDiscovery = WifiDirectState.unsupported;
    }
    notifyListeners();
  }

  Future<void> stopDiscovery() {
    _discoveryWanted = false;
    return _serialize(
      () => _discoveryQueue,
      (next) => _discoveryQueue = next,
      _stopDiscovery,
    );
  }

  /// Restarts Wi-Fi Direct discovery after a Wi-Fi Direct connection ended.
  Future<void> _resumeWifiDirectDiscovery() => _serialize(
    () => _discoveryQueue,
    (next) => _discoveryQueue = next,
    () async {
      if (_discoveryWanted) await _startWifiDirectDiscovery();
    },
  );

  Future<void> _stopDiscovery() async {
    _pruneTimer?.cancel();
    _pruneTimer = null;
    await _lanSubscription?.cancel();
    if (_lanSubscription != null) await _releaseMulticast();
    _lanSubscription = null;
    await _lanDiscovery.stop();
    await _wifiDirectSubscription?.cancel();
    _wifiDirectSubscription = null;
    if (_wifiDirectDiscovery == WifiDirectState.active) {
      await platform.stopWifiDirectDiscovery();
    }
    _wifiDirectDiscovery = WifiDirectState.off;
    _registry?.clear();
    notifyListeners();
  }

  /// Sends [selection] to [device]. The result is reported through
  /// [sendStatus], [sendOutcome] and [sendError].
  Future<void> send(
    NearbyDevice device,
    ShareSelection selection, {
    required String looseSongsFolderName,
    String? appVersion,
  }) async {
    if (_sendStatus != SendStatus.idle &&
        _sendStatus != SendStatus.done &&
        _sendStatus != SendStatus.failed) {
      return;
    }
    _sendTarget = device;
    _sendCode = null;
    _sendLink = null;
    _sent = 0;
    _sendTotal = 0;
    _sendOutcome = null;
    _sendError = null;
    _sendCancelled = false;
    _sendTrusted = false;
    _sendIdentityChanged = false;
    _setSend(SendStatus.preparing);

    SharePackage? package;
    var wifiDirectUsed = false;
    try {
      await ensureReady();
      package = await backup.createShareFile(
        folderIds: selection.folderIds,
        songIds: selection.songIds,
        looseSongsFolderName: looseSongsFolderName,
        appVersion: appVersion,
      );
      _sendTotal = package.summary.totalBytes;
      final hash =
          (await sha256.bind(File(package.path).openRead()).first).toString();
      _throwIfCancelled();

      _setSend(SendStatus.connecting);
      SecureSocket? socket;
      String? fingerprint;
      final lan = device.lan;
      if (lan != null) {
        try {
          socket = await _connectPinned(lan.address, lan.port, lan.fingerprint);
          fingerprint = lan.fingerprint;
          _sendLink = LinkType.lan;
        } catch (e) {
          debugPrint('⚠️ Share: LAN connection failed: $e');
        }
      }
      _throwIfCancelled();
      final wifiDirect = device.wifiDirect;
      if (socket == null && wifiDirect != null) {
        _sendLink = LinkType.wifiDirect;
        notifyListeners();
        wifiDirectUsed = true;
        try {
          final address = await platform.connectWifiDirect(
            networkName: wifiDirect.networkName,
            passphrase: wifiDirect.passphrase,
            deviceAddress: wifiDirect.deviceAddress,
          );
          _throwIfCancelled();
          socket = await _connectPinned(
            InternetAddress(address),
            wifiDirect.port,
            wifiDirect.fingerprint,
            attempts: 3,
          );
          fingerprint = wifiDirect.fingerprint;
        } on ShareException {
          rethrow;
        } catch (e) {
          debugPrint('⚠️ Share: Wi-Fi Direct connection failed: $e');
        }
      }
      if (socket == null || fingerprint == null) {
        throw const ShareException(ShareError.connectFailed);
      }
      _throwIfCancelled();

      final pinned = fingerprint;
      PeerInfo? receiver;
      final session = ShareSenderSession(
        socket: socket,
        me: _me(appVersion),
        identity: _identity!,
        receiverFingerprint: fingerprint,
        zipPath: package.path,
        summary: package.summary,
        zipSha256: hash,
      );
      _sendSession = session;
      final outcome = await session.run(
        onAwaitingAnswer: (peer, code) {
          receiver = peer;
          _sendCode = code;
          _sendTrusted = _trusted?.isTrusted(pinned) ?? false;
          _sendIdentityChanged =
              _trusted?.identityChanged(peer.id, pinned) ?? false;
          _setSend(SendStatus.awaitingAnswer);
        },
        onAccepted: () => _setSend(SendStatus.sending),
        onProgress: (received, total) {
          _sent = received;
          _sendTotal = total;
          notifyListeners();
        },
      );
      final peer = receiver;
      if (peer != null) {
        await _trusted?.remember(
          id: peer.id,
          alias: peer.alias,
          fingerprint: pinned,
        );
      }
      _sendOutcome = outcome;
      _setSend(SendStatus.done);
    } catch (e) {
      debugPrint('⚠️ Share: sending failed: $e');
      _sendError = _sendCancelled
          ? ShareError.cancelled
          : e is ShareException
          ? e.error
          : ShareError.connectFailed;
      _setSend(SendStatus.failed);
    } finally {
      _sendSession = null;
      if (package != null) {
        try {
          await File(package.path).delete();
        } catch (_) {}
      }
      if (wifiDirectUsed) {
        await platform.disconnectWifiDirect();
        await _resumeWifiDirectDiscovery();
      }
    }
  }

  Future<SecureSocket> _connectPinned(
    InternetAddress address,
    int port,
    String fingerprint, {
    int attempts = 1,
  }) async {
    Object? lastError;
    for (var i = 0; i < attempts; i++) {
      if (i > 0) await Future<void>.delayed(const Duration(seconds: 1));
      try {
        final socket = await SecureSocket.connect(
          address,
          port,
          timeout: connectTimeout,
          onBadCertificate: (certificate) =>
              certificateFingerprint(certificate.der) == fingerprint,
        );
        final peer = socket.peerCertificate;
        if (peer == null || certificateFingerprint(peer.der) != fingerprint) {
          socket.destroy();
          throw const ShareException(ShareError.protocol, 'certificate mismatch');
        }
        return socket;
      } catch (e) {
        lastError = e;
      }
    }
    throw lastError!;
  }

  void _throwIfCancelled() {
    if (_sendCancelled) throw const ShareException(ShareError.cancelled);
  }

  Future<void> cancelSend() async {
    _sendCancelled = true;
    await _sendSession?.cancel();
    if (_sendLink == LinkType.wifiDirect && _sendSession == null) {
      await platform.disconnectWifiDirect();
    }
  }

  /// Back to the device list after a finished or failed share.
  void resetSend() {
    if (_sendStatus == SendStatus.done || _sendStatus == SendStatus.failed) {
      _sendTarget = null;
      _sendOutcome = null;
      _sendError = null;
      _setSend(SendStatus.idle);
    }
  }

  void _setSend(SendStatus status) {
    _sendStatus = status;
    notifyListeners();
  }

  /// Summary preview for a free user, see [ShareSummary.preview].
  static ImportPreview previewLimits(
    ShareSummary summary, {
    required ImportLimits? limits,
    required int existingFolderCount,
    int? mergeTargetSongCount,
  }) {
    if (limits == null) return const ImportPreview();
    return summary.preview(
      maxFolders: limits.maxFolders,
      maxSongsPerFolder: limits.maxSongsPerFolder,
      existingFolderCount: existingFolderCount,
      mergeTargetSongCount: mergeTargetSongCount,
    );
  }

  bool _disposed = false;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    stopReceiving();
    stopDiscovery().whenComplete(_lanDiscovery.dispose);
    super.dispose();
  }
}
