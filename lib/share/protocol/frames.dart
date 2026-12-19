import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

/// Version of the NFC Radio share protocol. Devices with another version
/// refuse to talk to each other and ask the user to update.
const int shareProtocolVersion = 1;

/// Largest frame accepted: data chunks are 64 KB, control frames are small.
const int maxFrameLength = 256 * 1024;

/// Largest HELLO frame accepted.
const int maxHelloLength = 4 * 1024;

enum FrameType {
  hello(1),
  offer(2),
  accept(3),
  decline(4),
  data(5),
  ack(6),
  done(7),
  result(8),
  error(9),
  cancel(10);

  final int code;
  const FrameType(this.code);

  static FrameType? fromCode(int code) {
    for (final type in values) {
      if (type.code == code) return type;
    }
    return null;
  }
}

/// Why a share did not complete.
enum ShareError {
  connectFailed,
  closed,
  timeout,
  protocol,
  versionMismatch,
  declined,
  busy,
  tooLarge,
  noSpace,
  hashMismatch,
  importFailed,
  cancelled;

  static ShareError fromName(Object? name) =>
      values.asNameMap()[name] ?? ShareError.protocol;
}

class ShareException implements Exception {
  final ShareError error;
  final String? detail;

  const ShareException(this.error, [this.detail]);

  @override
  String toString() =>
      'ShareException(${error.name}${detail == null ? '' : ': $detail'})';
}

class Frame {
  final FrameType type;
  final Uint8List payload;

  const Frame(this.type, this.payload);

  Map<String, dynamic> get json {
    try {
      final decoded = jsonDecode(utf8.decode(payload));
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    throw const ShareException(ShareError.protocol, 'invalid JSON frame');
  }
}

/// Frame layout: 4 bytes big-endian length of the rest, 1 byte type, payload.
Uint8List encodeFrame(FrameType type, List<int> payload) {
  final frame = Uint8List(5 + payload.length);
  ByteData.sublistView(frame).setUint32(0, payload.length + 1);
  frame[4] = type.code;
  frame.setRange(5, frame.length, payload);
  return frame;
}

Uint8List encodeJsonFrame(FrameType type, [Map<String, dynamic>? json]) =>
    encodeFrame(type, utf8.encode(jsonEncode(json ?? const {})));

/// Splits a byte stream into [Frame]s.
class FrameReader {
  static const int _maxQueued = 8;

  late final StreamSubscription<List<int>> _subscription;
  final _frames = <Frame>[];
  final _waiters = <Completer<Frame>>[];
  final _closed = Completer<void>();
  Uint8List _buffer = Uint8List(64 * 1024);
  int _length = 0;
  Object? _error;

  FrameReader(Stream<List<int>> stream) {
    _subscription = stream.listen(
      _onData,
      onError: (Object e) => _close(e),
      onDone: () => _close(const ShareException(ShareError.closed)),
      cancelOnError: true,
    );
  }

  /// Completes when the connection ended (with an error or not).
  Future<void> get closed => _closed.future;

  bool get isClosed => _closed.isCompleted;

  /// The next frame, or a [ShareException] if the connection ended or
  /// nothing arrived within [timeout].
  Future<Frame> next({Duration? timeout}) {
    if (_frames.isNotEmpty) {
      final frame = _frames.removeAt(0);
      if (_frames.length < _maxQueued && _subscription.isPaused) {
        _subscription.resume();
      }
      return Future.value(frame);
    }
    if (_error != null) return Future.error(_error!);
    final waiter = Completer<Frame>();
    _waiters.add(waiter);
    if (timeout == null) return waiter.future;
    return waiter.future.timeout(
      timeout,
      onTimeout: () {
        _waiters.remove(waiter);
        throw const ShareException(ShareError.timeout);
      },
    );
  }

  Future<void> cancel() async {
    _close(const ShareException(ShareError.closed));
    await _subscription.cancel();
  }

  void _onData(List<int> data) {
    if (_length + data.length > _buffer.length) {
      var size = _buffer.length;
      while (size < _length + data.length) {
        size *= 2;
      }
      _buffer = Uint8List(size)..setRange(0, _length, _buffer);
    }
    _buffer.setRange(_length, _length + data.length, data);
    _length += data.length;

    var offset = 0;
    while (_length - offset >= 5) {
      final frameLength = ByteData.sublistView(
        _buffer,
        offset,
        offset + 4,
      ).getUint32(0);
      if (frameLength < 1 || frameLength > maxFrameLength) {
        _close(const ShareException(ShareError.protocol, 'bad frame length'));
        _subscription.cancel();
        return;
      }
      if (_length - offset - 4 < frameLength) break;
      final type = FrameType.fromCode(_buffer[offset + 4]);
      final payload = Uint8List.fromList(
        Uint8List.sublistView(_buffer, offset + 5, offset + 4 + frameLength),
      );
      offset += 4 + frameLength;
      if (type == null) {
        _close(const ShareException(ShareError.protocol, 'bad frame type'));
        _subscription.cancel();
        return;
      }
      _deliver(Frame(type, payload));
    }
    if (offset > 0) {
      _buffer.setRange(0, _length - offset, _buffer, offset);
      _length -= offset;
    }
    if (_frames.length >= _maxQueued && !_subscription.isPaused) {
      _subscription.pause();
    }
  }

  void _deliver(Frame frame) {
    if (_waiters.isNotEmpty) {
      _waiters.removeAt(0).complete(frame);
    } else {
      _frames.add(frame);
    }
  }

  void _close(Object error) {
    _error ??= error;
    for (final waiter in _waiters) {
      if (!waiter.isCompleted) waiter.completeError(_error!);
    }
    _waiters.clear();
    if (!_closed.isCompleted) _closed.complete();
  }
}
