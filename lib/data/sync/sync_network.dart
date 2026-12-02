import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'sync_link.dart';

/// Ein wartendes Handy im selben Netz.
class SyncAddress {
  const SyncAddress({required this.host, required this.port, this.name});

  final String host;
  final int port;
  final String? name;

  /// So, wie man die Adresse abtippt; der übliche Port bleibt weg.
  String get label => port == SyncNetwork.defaultPort ? host : '$host:$port';

  /// Liest eine getippte Adresse; `null`, wenn sie keine ist.
  static SyncAddress? tryParse(String text) {
    final match = RegExp(
      r'^\s*(\d{1,3}(?:\.\d{1,3}){3})(?::(\d{1,5}))?\s*$',
    ).firstMatch(text);
    if (match == null) return null;
    final host = match.group(1)!;
    if (host.split('.').any((p) => int.parse(p) > 255)) return null;
    final port = int.tryParse(match.group(2) ?? '') ?? SyncNetwork.defaultPort;
    if (port < 1 || port > 65535) return null;
    return SyncAddress(host: host, port: port);
  }
}

/// Das wartende Handy: nimmt Verbindungen an, bis es geschlossen wird.
abstract interface class SyncServer {
  /// Adressen im Heimnetz zum Abtippen.
  List<String> get addresses;

  int get port;

  Stream<SyncLink> get connections;

  Future<void> close();
}

/// Verbindungen im eigenen Netz; nichts verlässt das WLAN.
abstract interface class SyncNetwork {
  static const int defaultPort = 47632;
  static const int discoveryPort = 47631;

  /// Wartet auf Verbindungen und ist unter [name] auffindbar.
  Future<SyncServer> serve(String name);

  Future<SyncLink> connect(SyncAddress address);

  /// Die wartenden Handys, bei jeder Änderung die ganze Liste.
  Stream<List<SyncAddress>> discover();
}

const String _question = 'NXCSYNC?';
const String _answer = 'NXCSYNC!';

FramedSyncLink _socketLink(Socket socket) {
  socket.setOption(SocketOption.tcpNoDelay, true);
  return FramedSyncLink(
    input: socket,
    write: (bytes) async {
      socket.add(bytes);
      await socket.flush();
    },
    close: () async {
      try {
        await socket.flush();
        await socket.close();
      } finally {
        socket.destroy();
      }
    },
  );
}

/// Verbindungen über TCP, Auffinden über eine Anfrage an alle im Netz (UDP).
class IoSyncNetwork implements SyncNetwork {
  const IoSyncNetwork();

  static Future<List<InternetAddress>> _ownAddresses() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
      );
      return <InternetAddress>[
        for (final i in interfaces)
          for (final a in i.addresses)
            if (!a.isLoopback && _private(a.rawAddress)) a,
      ];
    } on SocketException {
      return const <InternetAddress>[];
    }
  }

  static bool _private(Uint8List a) =>
      a[0] == 10 ||
      (a[0] == 172 && a[1] >= 16 && a[1] < 32) ||
      (a[0] == 192 && a[1] == 168);

  @override
  Future<SyncServer> serve(String name) async {
    ServerSocket server;
    try {
      server = await ServerSocket.bind(
        InternetAddress.anyIPv4,
        SyncNetwork.defaultPort,
      );
    } on SocketException {
      try {
        server = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
      } on SocketException catch (e) {
        throw SyncException(SyncError.failed, e.message);
      }
    }
    RawDatagramSocket? responder;
    try {
      responder = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        SyncNetwork.discoveryPort,
        reuseAddress: true,
      );
      final socket = responder;
      final reply = utf8.encode(
        '$_answer${jsonEncode(<String, Object?>{'port': server.port, 'name': name})}',
      );
      socket.listen((event) {
        if (event != RawSocketEvent.read) return;
        final datagram = socket.receive();
        if (datagram == null) return;
        if (utf8.decode(datagram.data, allowMalformed: true) == _question) {
          socket.send(reply, datagram.address, datagram.port);
        }
      });
    } on SocketException {
      // Ohne Auffinden bleibt das Abtippen der Adresse.
    }
    return _IoSyncServer(server, responder, <String>[
      for (final a in await _ownAddresses()) a.address,
    ]);
  }

  @override
  Future<SyncLink> connect(SyncAddress address) async {
    try {
      return _socketLink(
        await Socket.connect(
          address.host,
          address.port,
          timeout: const Duration(seconds: 8),
        ),
      );
    } on SocketException catch (e) {
      throw SyncException(SyncError.unreachable, e.message);
    }
  }

  @override
  Stream<List<SyncAddress>> discover() {
    RawDatagramSocket? socket;
    Timer? timer;
    final found = <String, SyncAddress>{};
    late final StreamController<List<SyncAddress>> controller;
    Future<void> ask() async {
      final target = socket;
      if (target == null) return;
      final question = utf8.encode(_question);
      final targets = <String>{
        '255.255.255.255',
        for (final a in await _ownAddresses())
          '${a.address.substring(0, a.address.lastIndexOf('.'))}.255',
      };
      for (final t in targets) {
        try {
          target.send(question, InternetAddress(t), SyncNetwork.discoveryPort);
        } on SocketException {
          // Manche Netze erlauben das nicht.
        }
      }
    }

    controller = StreamController<List<SyncAddress>>(
      onListen: () async {
        try {
          final bound = await RawDatagramSocket.bind(
            InternetAddress.anyIPv4,
            0,
          );
          if (controller.isClosed) {
            bound.close();
            return;
          }
          bound.broadcastEnabled = true;
          socket = bound;
          bound.listen((event) {
            if (event != RawSocketEvent.read) return;
            final datagram = bound.receive();
            if (datagram == null) return;
            final address = _parseAnswer(datagram);
            if (address == null || controller.isClosed) return;
            if (found.containsKey(address.label)) return;
            found[address.label] = address;
            controller.add(found.values.toList());
          });
          await ask();
          timer = Timer.periodic(
            const Duration(milliseconds: 1500),
            (_) => unawaited(ask()),
          );
        } on SocketException {
          // Nur das Abtippen bleibt.
        }
      },
      onCancel: () async {
        timer?.cancel();
        socket?.close();
        socket = null;
        unawaited(controller.close());
      },
    );
    return controller.stream;
  }

  static SyncAddress? _parseAnswer(Datagram datagram) {
    final text = utf8.decode(datagram.data, allowMalformed: true);
    if (!text.startsWith(_answer)) return null;
    try {
      final json = jsonDecode(text.substring(_answer.length)) as Map;
      final port = json['port'], name = json['name'];
      if (port is! int || port < 1 || port > 65535) return null;
      return SyncAddress(
        host: datagram.address.address,
        port: port,
        name: name is String && name.length <= 60 ? name : null,
      );
    } on Object {
      return null;
    }
  }
}

class _IoSyncServer implements SyncServer {
  _IoSyncServer(this._server, this._responder, this.addresses);

  final ServerSocket _server;
  final RawDatagramSocket? _responder;

  @override
  final List<String> addresses;

  @override
  int get port => _server.port;

  @override
  late final Stream<SyncLink> connections = _server.map(_socketLink);

  @override
  Future<void> close() async {
    _responder?.close();
    await _server.close();
  }
}
