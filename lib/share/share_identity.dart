import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:pointycastle/export.dart' as pc;
import 'package:uuid/uuid.dart';

/// Hive box with the nearby share identity and device name. Kept out of the
/// `settings` box so the private key never ends up in a backup.
const String nearbyShareBoxName = 'nearby_share';

/// Stable device ID and self-signed TLS certificate of this installation.
class ShareIdentity {
  static const String _idKey = 'device_id';
  static const String _certKey = 'certificate_pem';
  static const String _keyKey = 'private_key_pem';

  final String deviceId;
  final String certificatePem;
  final String privateKeyPem;

  /// SHA-256 of the certificate (DER), lower-case hex.
  final String fingerprint;

  /// The certificate (DER). Its SHA-256 is the [fingerprint].
  final List<int> certificateDer;

  ShareIdentity._({
    required this.deviceId,
    required this.certificatePem,
    required this.privateKeyPem,
  }) : certificateDer = _pemToDer(certificatePem),
       fingerprint = certificateFingerprint(_pemToDer(certificatePem)) {
    _privateKey();
  }

  /// TLS server context with this identity's certificate.
  SecurityContext serverContext() => SecurityContext()
    ..useCertificateChainBytes(utf8.encode(certificatePem))
    ..usePrivateKeyBytes(utf8.encode(privateKeyPem));

  /// ECDSA P-256/SHA-256 signature of [message] as 64 bytes (r, s), see
  /// [verifyShareSignature].
  List<int> sign(List<int> message) {
    final signer = pc.ECDSASigner(
      pc.SHA256Digest(),
      pc.HMac(pc.SHA256Digest(), 64),
    )..init(true, pc.PrivateKeyParameter<pc.ECPrivateKey>(_privateKey()));
    final signature =
        signer.generateSignature(Uint8List.fromList(message)) as pc.ECSignature;
    return [..._unsigned(signature.r, 32), ..._unsigned(signature.s, 32)];
  }

  pc.ECPrivateKey _privateKey() {
    final key = _Der.parse(_pemToDer(privateKeyPem));
    final d = key.children[1];
    if (key.tag != 0x30 || d.tag != 0x04 || d.content.length != 32) {
      throw const FormatException('Invalid private key');
    }
    return pc.ECPrivateKey(_bigInt(d.content), pc.ECCurve_secp256r1());
  }

  /// Loads the identity from [boxName], creating it on first use.
  static Future<ShareIdentity> load({
    String boxName = nearbyShareBoxName,
  }) async {
    final box = await Hive.openBox<dynamic>(boxName);
    final id = box.get(_idKey);
    final cert = box.get(_certKey);
    final key = box.get(_keyKey);
    if (id is String && cert is String && key is String) {
      try {
        return ShareIdentity._(
          deviceId: id,
          certificatePem: cert,
          privateKeyPem: key,
        );
      } catch (_) {
        // Corrupt entry: create a new identity below.
      }
    }
    final created = await Isolate.run(generate);
    await box.putAll({
      _idKey: created.deviceId,
      _certKey: created.certificatePem,
      _keyKey: created.privateKeyPem,
    });
    return created;
  }

  /// Creates a new identity with an EC P-256 key. Takes a moment on slow
  /// devices, so [load] runs it in an isolate.
  static ShareIdentity generate() {
    final random = pc.FortunaRandom()
      ..seed(
        pc.KeyParameter(
          Uint8List.fromList(
            List<int>.generate(32, (_) => Random.secure().nextInt(256)),
          ),
        ),
      );
    final domain = pc.ECCurve_secp256r1();
    final generator = pc.ECKeyGenerator()
      ..init(
        pc.ParametersWithRandom(pc.ECKeyGeneratorParameters(domain), random),
      );
    final pair = generator.generateKeyPair();
    final privateKey = pair.privateKey as pc.ECPrivateKey;
    final publicKey = pair.publicKey as pc.ECPublicKey;
    final publicBytes = publicKey.Q!.getEncoded(false);

    final name = _der(0x30, [
      _der(0x31, [
        _der(0x30, [
          _oid([2, 5, 4, 3]),
          _der(0x0C, utf8.encode('NFC Radio')),
        ]),
      ]),
    ]);
    final ecdsaWithSha256 = _der(0x30, [
      _oid([1, 2, 840, 10045, 4, 3, 2]),
    ]);
    final serial = List<int>.generate(16, (_) => random.nextUint8());
    serial[0] &= 0x7F;
    final tbs = _der(0x30, [
      _der(0xA0, [_derInt(BigInt.two)]),
      _der(0x02, serial),
      ecdsaWithSha256,
      name,
      _der(0x30, [
        _der(0x17, ascii.encode('200101000000Z')),
        _der(0x18, ascii.encode('20991231235959Z')),
      ]),
      name,
      _der(0x30, [
        _der(0x30, [
          _oid([1, 2, 840, 10045, 2, 1]),
          _oid([1, 2, 840, 10045, 3, 1, 7]),
        ]),
        _der(0x03, [0, ...publicBytes]),
      ]),
    ]);

    final signer = pc.ECDSASigner(
      pc.SHA256Digest(),
      pc.HMac(pc.SHA256Digest(), 64),
    )..init(true, pc.PrivateKeyParameter<pc.ECPrivateKey>(privateKey));
    final signature =
        signer.generateSignature(Uint8List.fromList(tbs)) as pc.ECSignature;
    final certificate = _der(0x30, [
      tbs,
      ecdsaWithSha256,
      _der(0x03, [
        0,
        ..._der(0x30, [_derInt(signature.r), _derInt(signature.s)]),
      ]),
    ]);

    final d = _unsigned(privateKey.d!, 32);
    final ecKey = _der(0x30, [
      _derInt(BigInt.one),
      _der(0x04, d),
      _der(0xA0, [
        _oid([1, 2, 840, 10045, 3, 1, 7]),
      ]),
      _der(0xA1, [
        _der(0x03, [0, ...publicBytes]),
      ]),
    ]);

    return ShareIdentity._(
      deviceId: const Uuid().v4(),
      certificatePem: _pem('CERTIFICATE', certificate),
      privateKeyPem: _pem('EC PRIVATE KEY', ecKey),
    );
  }

  static List<int> _pemToDer(String pem) {
    final body = pem
        .split('\n')
        .where((line) => line.isNotEmpty && !line.startsWith('-----'))
        .join();
    return base64.decode(body);
  }

  static String _pem(String label, List<int> der) {
    final encoded = base64.encode(der);
    final lines = [
      for (var i = 0; i < encoded.length; i += 64)
        encoded.substring(i, min(i + 64, encoded.length)),
    ];
    return '-----BEGIN $label-----\n${lines.join('\n')}\n-----END $label-----\n';
  }

  static List<int> _der(int tag, Object content) {
    final bytes = content is List<List<int>>
        ? [for (final part in content) ...part]
        : content as List<int>;
    final length = bytes.length;
    final List<int> lengthBytes;
    if (length < 0x80) {
      lengthBytes = [length];
    } else {
      final octets = <int>[];
      for (var v = length; v > 0; v >>= 8) {
        octets.insert(0, v & 0xFF);
      }
      lengthBytes = [0x80 | octets.length, ...octets];
    }
    return [tag, ...lengthBytes, ...bytes];
  }

  static List<int> _derInt(BigInt value) {
    var bytes = _unsigned(value, 0);
    if (bytes.isEmpty) bytes = [0];
    if (bytes.first & 0x80 != 0) bytes = [0, ...bytes];
    return _der(0x02, bytes);
  }

  static List<int> _unsigned(BigInt value, int minLength) {
    final bytes = <int>[];
    for (var v = value; v > BigInt.zero; v >>= 8) {
      bytes.insert(0, (v & BigInt.from(0xFF)).toInt());
    }
    while (bytes.length < minLength) {
      bytes.insert(0, 0);
    }
    return bytes;
  }

  static List<int> _oid(List<int> parts) {
    final bytes = <int>[parts[0] * 40 + parts[1]];
    for (final part in parts.skip(2)) {
      final chunk = <int>[part & 0x7F];
      for (var v = part >> 7; v > 0; v >>= 7) {
        chunk.insert(0, 0x80 | (v & 0x7F));
      }
      bytes.addAll(chunk);
    }
    return _der(0x06, bytes);
  }
}

/// What a sender signs to prove it owns its certificate. It covers the
/// receiver certificate the sender connected to, so the signature is useless
/// to a device in the middle with another certificate.
List<int> handshakeMessage(
  String receiverFingerprint,
  List<int> senderNonce,
  List<int> receiverNonce,
) => [
  ...utf8.encode('nfc-radio-share-v1'),
  ...utf8.encode(receiverFingerprint),
  ...senderNonce,
  ...receiverNonce,
];

/// Checks that [signature] over [message] was made with the key of
/// [certificateDer], a certificate as created by [ShareIdentity.generate].
/// Returns the certificate's fingerprint; throws [FormatException] otherwise.
String verifyShareSignature(
  List<int> certificateDer,
  List<int> message,
  List<int> signature,
) {
  if (certificateDer.length > 2048 || signature.length != 64) {
    throw const FormatException('Invalid signature');
  }
  try {
    return _verify(certificateDer, message, signature);
  } on FormatException {
    rethrow;
  } catch (e) {
    throw FormatException('Invalid certificate: $e');
  }
}

String _verify(
  List<int> certificateDer,
  List<int> message,
  List<int> signature,
) {
  final certificate = _Der.parse(certificateDer);
  final tbs = certificate.children.first;
  if (certificate.tag != 0x30 || tbs.tag != 0x30 || tbs.children.length < 7) {
    throw const FormatException('Invalid certificate');
  }
  final spki = tbs.children[6];
  final algorithm = spki.children.first;
  final key = spki.children[1];
  if (spki.tag != 0x30 ||
      algorithm.children.length != 2 ||
      !_sameBytes(algorithm.children[0].content, _ecPublicKeyOid) ||
      !_sameBytes(algorithm.children[1].content, _p256Oid) ||
      key.tag != 0x03 ||
      key.content.length != 66 ||
      key.content.first != 0) {
    throw const FormatException('Unsupported key');
  }
  final domain = pc.ECCurve_secp256r1();
  final pc.ECPoint? point;
  try {
    point = domain.curve.decodePoint(key.content.sublist(1));
  } catch (_) {
    throw const FormatException('Invalid public key');
  }
  final verifier = pc.ECDSASigner(pc.SHA256Digest())
    ..init(
      false,
      pc.PublicKeyParameter<pc.ECPublicKey>(pc.ECPublicKey(point, domain)),
    );
  final valid = verifier.verifySignature(
    Uint8List.fromList(message),
    pc.ECSignature(
      _bigInt(signature.sublist(0, 32)),
      _bigInt(signature.sublist(32)),
    ),
  );
  if (!valid) throw const FormatException('Wrong signature');
  return certificateFingerprint(certificateDer);
}

const List<int> _ecPublicKeyOid = [0x2A, 0x86, 0x48, 0xCE, 0x3D, 0x02, 0x01];
const List<int> _p256Oid = [0x2A, 0x86, 0x48, 0xCE, 0x3D, 0x03, 0x01, 0x07];

bool _sameBytes(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

BigInt _bigInt(List<int> bytes) {
  var value = BigInt.zero;
  for (final byte in bytes) {
    value = (value << 8) | BigInt.from(byte);
  }
  return value;
}

/// Just enough DER parsing for the certificates and keys this app creates.
class _Der {
  final int tag;
  final List<int> content;

  _Der(this.tag, this.content);

  /// Child elements of a constructed element (SEQUENCE, SET, [n]).
  List<_Der> get children {
    if (tag & 0x20 == 0) throw const FormatException('Not constructed');
    final result = <_Der>[];
    var offset = 0;
    while (offset < content.length) {
      final (node, next) = _read(content, offset);
      result.add(node);
      offset = next;
    }
    return result;
  }

  static _Der parse(List<int> bytes) {
    final (node, next) = _read(bytes, 0);
    if (next != bytes.length) throw const FormatException('Trailing data');
    return node;
  }

  static (_Der, int) _read(List<int> bytes, int offset) {
    if (offset + 2 > bytes.length) throw const FormatException('Truncated');
    final tag = bytes[offset];
    var length = bytes[offset + 1];
    var position = offset + 2;
    if (length & 0x80 != 0) {
      final count = length & 0x7F;
      if (count == 0 || count > 3 || position + count > bytes.length) {
        throw const FormatException('Invalid length');
      }
      length = 0;
      for (var i = 0; i < count; i++) {
        length = (length << 8) | bytes[position++];
      }
    }
    if (position + length > bytes.length) {
      throw const FormatException('Truncated');
    }
    return (_Der(tag, bytes.sublist(position, position + length)), position + length);
  }
}

/// SHA-256 fingerprint of a DER certificate, lower-case hex.
String certificateFingerprint(List<int> der) => sha256.convert(der).toString();

/// Random bytes for the verification code exchange.
List<int> randomNonce() =>
    List<int>.generate(16, (_) => Random.secure().nextInt(256));

/// Commitment the sender sends before it learns the receiver's nonce.
String nonceCommitment(List<int> nonce) => sha256.convert(nonce).toString();

/// 6-digit code both devices show. It depends on the receiver's certificate
/// and nonces of both sides; the sender commits to its nonce first, so a
/// device in the middle can only guess. The receiver limits aborted
/// handshakes, so guessing many times within one offer is not possible.
String verificationCode(
  String receiverFingerprint,
  List<int> senderNonce,
  List<int> receiverNonce,
) {
  final digest = sha256.convert([
    ...utf8.encode(receiverFingerprint),
    ...senderNonce,
    ...receiverNonce,
  ]).bytes;
  final value =
      ((digest[0] << 24) | (digest[1] << 16) | (digest[2] << 8) | digest[3]) &
      0x7FFFFFFF;
  return (value % 1000000).toString().padLeft(6, '0');
}
