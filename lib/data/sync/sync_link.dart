import 'dart:async';
import 'dart:typed_data';

/// Woran ein Abgleich scheitern kann.
enum SyncError {
  unreachable,
  connectionLost,
  cancelled,
  timeout,
  protocol,
  invalidData,
  failed,
}

class SyncException implements Exception {
  const SyncException(this.error, [this.detail]);

  final SyncError error;
  final String? detail;

  @override
  String toString() =>
      'SyncException(${error.name}${detail == null ? '' : ', $detail'})';
}

/// Verbindung, die ganze Nachrichten in beide Richtungen überträgt.
abstract interface class SyncLink {
  Future<void> send(Uint8List message);

  /// Die nächste Nachricht. Wirft [SyncException].
  Future<Uint8List> receive({required Duration timeout});

  Future<void> close();
}

/// Nachrichten mit vorangestellter Länge (4 Byte) auf einem Byte-Strom, also
/// über TCP.
class FramedSyncLink implements SyncLink {
  FramedSyncLink({
    required Stream<List<int>> input,
    required Future<void> Function(Uint8List bytes) write,
    required Future<void> Function() close,
  }) : _write = write,
       _close = close {
    _subscription = input.listen(
      _onData,
      onError: (Object _) => _end(),
      onDone: _end,
      cancelOnError: true,
    );
  }

  /// Größer ist keine Nachricht; Fotos kommen in mehreren.
  static const int maxMessage = 48 * 1024 * 1024;

  final Future<void> Function(Uint8List bytes) _write;
  final Future<void> Function() _close;
  late final StreamSubscription<List<int>> _subscription;
  final BytesBuilder _buffer = BytesBuilder(copy: false);
  final List<Uint8List> _messages = <Uint8List>[];
  Completer<void>? _waiting;
  bool _ended = false;
  bool _closed = false;

  void _onData(List<int> chunk) {
    _buffer.add(chunk);
    while (_buffer.length >= 4) {
      final bytes = _buffer.takeBytes();
      final length = ByteData.sublistView(bytes, 0, 4).getUint32(0);
      if (length > maxMessage) {
        _end();
        return;
      }
      if (bytes.length < 4 + length) {
        _buffer.add(bytes);
        return;
      }
      _messages.add(Uint8List.sublistView(bytes, 4, 4 + length));
      if (bytes.length > 4 + length) {
        _buffer.add(Uint8List.sublistView(bytes, 4 + length));
      }
      _wake();
    }
  }

  void _end() {
    _ended = true;
    _wake();
  }

  void _wake() {
    final waiting = _waiting;
    _waiting = null;
    waiting?.complete();
  }

  @override
  Future<void> send(Uint8List message) async {
    if (_closed) throw const SyncException(SyncError.connectionLost);
    final framed = Uint8List(4 + message.length);
    ByteData.sublistView(framed).setUint32(0, message.length);
    framed.setRange(4, framed.length, message);
    try {
      await _write(framed);
    } on Object catch (e) {
      throw SyncException(SyncError.connectionLost, '$e');
    }
  }

  @override
  Future<Uint8List> receive({required Duration timeout}) async {
    while (_messages.isEmpty) {
      if (_ended || _closed) {
        throw const SyncException(SyncError.connectionLost);
      }
      final waiting = _waiting = Completer<void>();
      try {
        await waiting.future.timeout(timeout);
      } on TimeoutException {
        throw const SyncException(SyncError.timeout);
      }
    }
    return _messages.removeAt(0);
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _wake();
    try {
      await _close();
    } on Object {
      // Schon getrennt.
    }
    // Nicht abwarten: nach dem Schließen kommt ohnehin nichts mehr.
    unawaited(_subscription.cancel());
  }
}
