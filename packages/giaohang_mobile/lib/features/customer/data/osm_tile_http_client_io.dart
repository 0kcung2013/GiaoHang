import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:http/retry.dart';

const _tileHost = 'tile.openstreetmap.org';
const _connectionTimeout = Duration(seconds: 8);
final _fallback = _OsmTileDns();

http.BaseClient createOsmTileHttpClient() => RetryClient(
  IOClient(
    HttpClient()
      ..connectionTimeout = _connectionTimeout
      ..connectionFactory = _connect,
  ),
);

Future<ConnectionTask<Socket>> _connect(
  Uri uri,
  String? proxyHost,
  int? proxyPort,
) async {
  if (proxyHost != null && proxyPort != null) {
    return Socket.startConnect(proxyHost, proxyPort);
  }
  if (uri.scheme != 'https') {
    return Socket.startConnect(uri.host, uri.port);
  }
  if (uri.host == _tileHost && uri.port == 443) {
    // startConnect can report lookup errors on the task's socket future. Check
    // resolution directly so that TLS and HTTP failures never use the fallback.
    try {
      await InternetAddress.lookup(_tileHost);
    } on SocketException {
      final address = await _fallback.lookup();
      final tcp = await Socket.startConnect(address, uri.port);
      return ConnectionTask.fromSocket(
        tcp.socket.then(
          (socket) => SecureSocket.secure(socket, host: _tileHost),
        ),
        tcp.cancel,
      );
    }
  }
  return SecureSocket.startConnect(uri.host, uri.port);
}

class _OsmTileDns {
  ({InternetAddress address, DateTime expiresAt})? _cache;
  Future<InternetAddress>? _inFlight;

  Future<InternetAddress> lookup() async {
    final cached = _cache;
    if (cached != null && cached.expiresAt.isAfter(DateTime.now())) {
      return cached.address;
    }
    final inFlight = _inFlight;
    if (inFlight != null) return inFlight;

    final lookup = _requestAddress();
    _inFlight = lookup;
    try {
      return await lookup;
    } finally {
      _inFlight = null;
    }
  }

  Future<InternetAddress> _requestAddress() async {
    // Send only the service hostname. Keep tile paths on OpenStreetMap.
    final endpoint = Uri.https('dns.google', '/resolve', {
      'name': _tileHost,
      'type': 'A',
    });
    final client = http.Client();
    try {
      final response = await client.get(endpoint).timeout(_connectionTimeout);
      if (response.statusCode != HttpStatus.ok) {
        throw const SocketException('OpenStreetMap DNS lookup failed');
      }
      final result = jsonDecode(response.body);
      if (result is Map<String, dynamic> &&
          result['Status'] == 0 &&
          result['Answer'] is List) {
        for (final record in (result['Answer'] as List).whereType<Map>()) {
          final data = record['data'];
          if (record['type'] != 1 || data is! String) continue;
          final address = InternetAddress.tryParse(data);
          if (address == null || address.type != InternetAddressType.IPv4) {
            continue;
          }
          final ttl = record['TTL'];
          if (ttl is int && ttl > 0) {
            _cache = (
              address: address,
              expiresAt: DateTime.now().add(
                Duration(seconds: ttl.clamp(0, 300)),
              ),
            );
          }
          return address;
        }
      }
      throw const SocketException('OpenStreetMap DNS address unavailable');
    } finally {
      client.close();
    }
  }
}
