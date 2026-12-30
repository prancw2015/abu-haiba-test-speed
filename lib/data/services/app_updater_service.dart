import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

enum UpdateStatus {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  readyToInstall,
  error,
}

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.versionName,
    required this.releaseTitle,
    required this.releaseNotes,
    required this.downloadUrl,
    required this.assetName,
    required this.assetSizeBytes,
    required this.htmlUrl,
    this.sha256 = '',
  });

  final String versionName;
  final String releaseTitle;
  final String releaseNotes;
  final String downloadUrl;
  final String assetName;
  final int assetSizeBytes;
  final String htmlUrl;
  final String sha256;

  Map<String, dynamic> toMap() {
    return {
      'versionName': versionName,
      'releaseTitle': releaseTitle,
      'releaseNotes': releaseNotes,
      'downloadUrl': downloadUrl,
      'assetName': assetName,
      'assetSizeBytes': assetSizeBytes,
      'htmlUrl': htmlUrl,
      'sha256': sha256,
    };
  }

  factory AppUpdateInfo.fromMap(Map<String, dynamic> map) {
    return AppUpdateInfo(
      versionName: (map['versionName'] as String?) ?? '',
      releaseTitle: (map['releaseTitle'] as String?) ?? '',
      releaseNotes: (map['releaseNotes'] as String?) ?? '',
      downloadUrl: (map['downloadUrl'] as String?) ?? '',
      assetName: (map['assetName'] as String?) ?? 'app-release.apk',
      assetSizeBytes: (map['assetSizeBytes'] as num?)?.toInt() ?? 0,
      htmlUrl: (map['htmlUrl'] as String?) ?? '',
      sha256: (map['sha256'] as String?) ?? '',
    );
  }
}

class UpdateProgressEvent {
  const UpdateProgressEvent({
    required this.status,
    this.progress = 0,
    this.detail = '',
    this.filePath,
    this.installResult,
    this.error,
  });

  final String status; // downloading, ready, error
  final double progress;
  final String detail;
  final String? filePath;
  final String? installResult;
  final String? error;
}

class AppUpdaterService {
  AppUpdaterService({
    MethodChannel? channel,
    EventChannel? progressChannel,
    http.Client? httpClient,
  })  : _channel = channel ??
            const MethodChannel('com.abuhaiba.testspeed/app_updater'),
        _progressChannel = progressChannel ??
            const EventChannel('com.abuhaiba.testspeed/app_updater_progress'),
        _httpClient = httpClient ?? http.Client();

  static const String githubOwner = 'prancw2015';
  static const String githubRepo = 'abu-haiba-test-speed';
  static const String versionJsonUrl =
      'https://raw.githubusercontent.com/$githubOwner/$githubRepo/releases/version.json';
  static const String latestReleaseApi =
      'https://api.github.com/repos/$githubOwner/$githubRepo/releases/latest';

  final MethodChannel _channel;
  final EventChannel _progressChannel;
  final http.Client _httpClient;

  Stream<UpdateProgressEvent>? _progressStream;

  Future<String> getCurrentVersion() async {
    if (!kIsWeb && Platform.isAndroid) {
      try {
        final v = await _channel.invokeMethod<String>('getAppVersion');
        if (v != null && v.isNotEmpty) return v;
      } catch (_) {}
    }
    return '1.0.0';
  }

  Future<AppUpdateInfo?> checkForUpdate({String? currentVersion}) async {
    final localVersion = currentVersion ?? await getCurrentVersion();

    if (!kIsWeb && Platform.isAndroid) {
      try {
        final raw = await _channel.invokeMapMethod<String, dynamic>(
          'checkForUpdate',
        );
        if (raw == null) return null;
        return AppUpdateInfo.fromMap(raw);
      } on MissingPluginException {
        // Fall through to pure Dart HTTP check in unit/widget tests
      } on PlatformException catch (e) {
        throw StateError(e.message ?? 'Update check failed');
      }
    }

    return _checkViaHttp(localVersion);
  }

  Future<AppUpdateInfo?> _checkViaHttp(String localVersion) async {
    try {
      final resp = await _httpClient
          .get(
            Uri.parse(
              '$versionJsonUrl?t=${DateTime.now().millisecondsSinceEpoch}',
            ),
            headers: const {'Cache-Control': 'no-cache'},
          )
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final json = jsonDecode(resp.body) as Map<String, dynamic>;
        final remote = (json['versionName'] as String? ?? '')
            .replaceAll(RegExp(r'^[vV]'), '')
            .trim();
        if (remote.isNotEmpty && isNewerVersion(remote, localVersion)) {
          final assets = (json['assets'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .toList();
          if (assets.isNotEmpty) {
            final chosen = assets.first;
            final dlUrl = (chosen['url'] as String?) ??
                (chosen['browser_download_url'] as String?) ??
                '';
            if (dlUrl.isNotEmpty) {
              return AppUpdateInfo(
                versionName: remote,
                releaseTitle:
                    (json['releaseTitle'] as String?) ?? 'الإصدار $remote',
                releaseNotes: (json['releaseNotes'] as String?) ??
                    'تحسينات عامة وإصلاحات للأخطاء.',
                downloadUrl: dlUrl,
                assetName: (chosen['name'] as String?) ?? 'app-release.apk',
                assetSizeBytes: (chosen['size'] as num?)?.toInt() ?? 0,
                htmlUrl: (json['htmlUrl'] as String?) ?? '',
                sha256: (chosen['sha256'] as String?) ?? '',
              );
            }
          }
        }
        return null;
      }
    } catch (_) {}

    final resp = await _httpClient
        .get(
          Uri.parse(latestReleaseApi),
          headers: const {'Accept': 'application/vnd.github+json'},
        )
        .timeout(const Duration(seconds: 15));
    if (resp.statusCode == 404) return null;
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw StateError('HTTP ${resp.statusCode}');
    }
    final json = jsonDecode(resp.body) as Map<String, dynamic>;
    final tag = (json['tag_name'] as String? ?? '')
        .replaceAll(RegExp(r'^[vV]'), '')
        .trim();
    if (tag.isEmpty || !isNewerVersion(tag, localVersion)) return null;
    final assets = (json['assets'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .where((a) => (a['name'] as String? ?? '').toLowerCase().endsWith('.apk'))
        .toList();
    if (assets.isEmpty) return null;
    final chosen = assets.first;
    return AppUpdateInfo(
      versionName: tag,
      releaseTitle: (json['name'] as String?) ?? 'الإصدار $tag',
      releaseNotes:
          (json['body'] as String?) ?? 'تحسينات عامة وإصلاحات للأخطاء.',
      downloadUrl: chosen['browser_download_url'] as String,
      assetName: chosen['name'] as String,
      assetSizeBytes: (chosen['size'] as num?)?.toInt() ?? 0,
      htmlUrl: (json['html_url'] as String?) ?? '',
    );
  }

  Future<String?> getCachedApkPath(AppUpdateInfo info) async {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      return await _channel.invokeMethod<String>(
        'getCachedApkPath',
        info.toMap(),
      );
    } catch (_) {
      return null;
    }
  }

  Stream<UpdateProgressEvent> get progressStream {
    _progressStream ??= _progressChannel.receiveBroadcastStream().map((event) {
      final map = Map<String, dynamic>.from(event as Map);
      return UpdateProgressEvent(
        status: (map['status'] as String?) ?? 'downloading',
        progress: (map['progress'] as num?)?.toDouble() ?? 0.0,
        detail: (map['detail'] as String?) ?? '',
        filePath: map['filePath'] as String?,
        installResult: map['installResult'] as String?,
        error: map['error'] as String?,
      );
    });
    return _progressStream!;
  }

  Future<void> startDownloadAndInstall(AppUpdateInfo info) async {
    if (kIsWeb || !Platform.isAndroid) {
      throw UnsupportedError('In-app APK installation is Android-only.');
    }
    await _channel.invokeMethod<bool>('startDownloadAndInstall', info.toMap());
  }

  Future<void> cancelDownload() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('cancelDownload');
    } catch (_) {}
  }

  Future<String> launchApkInstaller(String filePath) async {
    if (kIsWeb || !Platform.isAndroid) return 'FAILED';
    try {
      final res = await _channel.invokeMethod<String>(
        'launchApkInstaller',
        {'filePath': filePath},
      );
      return res ?? 'FAILED';
    } catch (_) {
      return 'FAILED';
    }
  }

  static bool isNewerVersion(String remote, String local) {
    final rParts = remote
        .split(RegExp(r'[^0-9]+'))
        .where((e) => e.isNotEmpty)
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
    final lParts = local
        .split(RegExp(r'[^0-9]+'))
        .where((e) => e.isNotEmpty)
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
    final maxLen =
        rParts.length > lParts.length ? rParts.length : lParts.length;
    for (var i = 0; i < maxLen; i++) {
      final r = i < rParts.length ? rParts[i] : 0;
      final l = i < lParts.length ? lParts[i] : 0;
      if (r > l) return true;
      if (r < l) return false;
    }
    return false;
  }
}
