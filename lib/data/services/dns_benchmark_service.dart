import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import '../../domain/models/diagnostic_models.dart';

class DnsBenchmarkService {
  const DnsBenchmarkService();

  static const _defaultProviders = [
    ('Cloudflare', '1.1.1.1'),
    ('Google DNS', '8.8.8.8'),
    ('Quad9', '9.9.9.9'),
    ('OpenDNS', '208.67.222.222'),
    ('AdGuard DNS', '94.140.14.14'),
  ];

  static const _gameAndCloudTargets = [
    ('Cloudflare Edge', 'Anycast', '1.1.1.1', 443),
    ('AWS Middle East', 'Bahrain (me-south-1)', 'dynamodb.me-south-1.amazonaws.com', 443),
    ('AWS UAE', 'Dubai (me-central-1)', 'dynamodb.me-central-1.amazonaws.com', 443),
    ('EU Central Gaming', 'Frankfurt (eu-central-1)', 'dynamodb.eu-central-1.amazonaws.com', 443),
    ('EU West Gaming', 'London (eu-west-2)', 'dynamodb.eu-west-2.amazonaws.com', 443),
    ('Google Edge', 'Global Anycast', '8.8.8.8', 443),
  ];

  Future<List<DnsBenchmarkResult>> benchmarkDns({
    List<String> systemDnsServers = const [],
  }) async {
    final providers = <(String, String, bool)>[
      for (final ip in systemDnsServers.take(2))
        if (InternetAddress.tryParse(ip)?.type == InternetAddressType.IPv4)
          ('Router / ISP DNS', ip, true),
      for (final p in _defaultProviders)
        if (!systemDnsServers.contains(p.$2)) (p.$1, p.$2, false),
    ];

    final results = await Future.wait(
      providers.map((p) => _probeSingleDns(p.$1, p.$2, isSystem: p.$3)),
    );

    results.sort((a, b) {
      if (a.success && !b.success) return -1;
      if (!a.success && b.success) return 1;
      return (a.latencyMs ?? 9999).compareTo(b.latencyMs ?? 9999);
    });

    return results;
  }

  Future<DnsBenchmarkResult> _probeSingleDns(
    String name,
    String ip, {
    required bool isSystem,
  }) async {
    final samples = <double>[];
    for (var i = 0; i < 3; i++) {
      final udpMs = await _udpDnsProbe(ip);
      if (udpMs != null) {
        samples.add(udpMs);
      } else {
        final tcpMs = await _tcpProbe(ip, 53);
        if (tcpMs != null) samples.add(tcpMs);
      }
    }

    if (samples.isEmpty) {
      return DnsBenchmarkResult(
        providerName: name,
        ipAddress: ip,
        success: false,
        isSystemDns: isSystem,
        error: 'Timed out',
      );
    }

    samples.sort();
    final median = samples[samples.length ~/ 2];
    return DnsBenchmarkResult(
      providerName: name,
      ipAddress: ip,
      latencyMs: (median * 10).round() / 10.0,
      success: true,
      isSystemDns: isSystem,
    );
  }

  Future<double?> _udpDnsProbe(String dnsIp) async {
    RawDatagramSocket? socket;
    try {
      final addr = InternetAddress.tryParse(dnsIp);
      if (addr == null) return null;
      socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      final query = _buildDnsQueryPacket('example.com');
      final completer = Completer<double?>();
      final sw = Stopwatch()..start();

      final timer = Timer(const Duration(milliseconds: 1400), () {
        if (!completer.isCompleted) completer.complete(null);
      });

      late final StreamSubscription<RawSocketEvent> sub;
      sub = socket.listen((event) {
        if (event == RawSocketEvent.read) {
          final dg = socket?.receive();
          if (dg != null && dg.data.length >= 12) {
            sw.stop();
            timer.cancel();
            unawaited(sub.cancel());
            if (!completer.isCompleted) {
              completer.complete(sw.elapsedMicroseconds / 1000.0);
            }
          }
        }
      });

      socket.send(query, addr, 53);
      return await completer.future;
    } catch (_) {
      return null;
    } finally {
      socket?.close();
    }
  }

  Future<List<GameServerPingResult>> benchmarkGameServers() async {
    return Future.wait(
      _gameAndCloudTargets.map((target) async {
        final samples = <double>[];
        for (var i = 0; i < 3; i++) {
          final ms = await _tcpProbe(target.$3, target.$4);
          if (ms != null) samples.add(ms);
          await Future<void>.delayed(const Duration(milliseconds: 60));
        }
        if (samples.isEmpty) {
          return GameServerPingResult(
            name: target.$1,
            region: target.$2,
            host: target.$3,
            port: target.$4,
            reachable: false,
          );
        }
        final sorted = List<double>.from(samples)..sort();
        final median = sorted[sorted.length ~/ 2];
        var jitter = 0.0;
        if (samples.length > 1) {
          for (var i = 1; i < samples.length; i++) {
            jitter += (samples[i] - samples[i - 1]).abs();
          }
          jitter /= (samples.length - 1);
        }
        return GameServerPingResult(
          name: target.$1,
          region: target.$2,
          host: target.$3,
          port: target.$4,
          latencyMs: (median * 10).round() / 10.0,
          jitterMs: (jitter * 10).round() / 10.0,
          reachable: true,
        );
      }),
    );
  }

  Future<double?> _tcpProbe(String host, int port) async {
    Socket? socket;
    try {
      final sw = Stopwatch()..start();
      socket = await Socket.connect(
        host,
        port,
        timeout: const Duration(milliseconds: 2200),
      );
      sw.stop();
      return sw.elapsedMicroseconds / 1000.0;
    } catch (_) {
      return null;
    } finally {
      socket?.destroy();
    }
  }

  Uint8List _buildDnsQueryPacket(String domain) {
    final txId = math.Random().nextInt(0xFFFF);
    final builder = BytesBuilder();
    // Header: ID, Flags (RD=1), QDCOUNT=1, AN/NS/AR=0
    builder.add([
      (txId >> 8) & 0xFF,
      txId & 0xFF,
      0x01,
      0x00,
      0x00,
      0x01,
      0x00,
      0x00,
      0x00,
      0x00,
      0x00,
      0x00,
    ]);
    for (final label in domain.split('.')) {
      builder.addByte(label.length);
      builder.add(label.codeUnits);
    }
    builder.addByte(0x00); // end of QNAME
    builder.add([0x00, 0x01]); // QTYPE = A
    builder.add([0x00, 0x01]); // QCLASS = IN
    return builder.toBytes();
  }
}
