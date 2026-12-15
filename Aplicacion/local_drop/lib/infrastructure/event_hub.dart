import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

/// One authenticated client; a bounded acknowledgement window prevents a slow
/// peer from accumulating an unbounded outbound socket queue.
class EventHub {
  EventHub(this.now, this.isAuthorized);
  final DateTime Function() now;
  final bool Function() isAuthorized;
  WebSocket? _socket;
  Timer? _heartbeat;
  DateTime? _lastPong;
  DateTime? _lastProgress;
  final Queue<int> _pending = Queue();
  int sequence = 0;

  Future<void> attach(HttpRequest request) async {
    await disconnect();
    final socket = await WebSocketTransformer.upgrade(
      request,
      compression: CompressionOptions.compressionOff,
      maxPayloadLength: 65536,
    );
    _socket = socket;
    _lastPong = now();
    socket.listen(
      (message) {
        if (_socket != socket) return;
        if (message is! String || utf8.encode(message).length > 65536) {
          unawaited(socket.close(1009));
          return;
        }
        try {
          final json = jsonDecode(message);
          if (json is! Map<String, dynamic>) throw const FormatException();
          if (json['type'] == 'pong') {
            _lastPong = now();
          } else if (json['type'] == 'ack' && json['sequence'] is int) {
            final ack = json['sequence'] as int;
            if (ack < 0 || ack > sequence) throw const FormatException();
            while (_pending.isNotEmpty && _pending.first <= ack) {
              _pending.removeFirst();
            }
          } else {
            throw const FormatException();
          }
        } catch (_) {
          unawaited(socket.close(1008));
        }
      },
      onDone: () {
        if (_socket == socket) {
          _socket = null;
          _heartbeat?.cancel();
        }
      },
      onError: (Object _) {
        if (_socket == socket) {
          _socket = null;
          _heartbeat?.cancel();
        }
      },
    );
    _heartbeat = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!isAuthorized() ||
          now().difference(_lastPong!) >= const Duration(seconds: 60)) {
        unawaited(disconnect());
        return;
      }
      socket.add(jsonEncode({'type': 'ping'}));
    });
    publish('resync');
  }

  void publish(String type, {String? transferId, int? revision}) {
    if (type == 'progress') {
      if (_lastProgress != null &&
          now().difference(_lastProgress!) <
              const Duration(milliseconds: 250)) {
        return;
      }
      _lastProgress = now();
    }
    sequence++;
    final socket = _socket;
    if (socket == null) return;
    if (_pending.length >= 100) {
      unawaited(disconnect(code: 4008));
      return;
    }
    _pending.add(sequence);
    socket.add(
      jsonEncode({
        'type': type,
        'sequence': sequence,
        'transferId': ?transferId,
        'revision': ?revision,
      }),
    );
  }

  Future<void> disconnect({int code = 1001}) async {
    _heartbeat?.cancel();
    _heartbeat = null;
    _pending.clear();
    final socket = _socket;
    _socket = null;
    // close() can await the peer indefinitely; never block shutdown/re-pairing.
    if (socket != null) {
      unawaited(socket.close(code).catchError((Object _) {}));
    }
  }
}
