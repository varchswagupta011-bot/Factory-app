import 'dart:async';
import 'dart:convert';
import 'dart:io' show File;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

enum AppTarget { owner, labor, customer, suite }

class UpdateManifest {
  const UpdateManifest({
    required this.version,
    required this.buildNumber,
    required this.ownerApkUrl,
    required this.laborApkUrl,
    required this.customerApkUrl,
    this.notes = '',
  });

  final String version;
  final int buildNumber;
  final String ownerApkUrl;
  final String laborApkUrl;
  final String customerApkUrl;
  final String notes;

  String apkUrlFor(AppTarget target) {
    switch (target) {
      case AppTarget.owner:
      case AppTarget.suite:
        return ownerApkUrl;
      case AppTarget.labor:
        return laborApkUrl;
      case AppTarget.customer:
        return customerApkUrl;
    }
  }

  factory UpdateManifest.fromJson(Map<String, dynamic> map) => UpdateManifest(
        version: (map['version'] ?? '1.0.0').toString(),
        buildNumber: ((map['buildNumber'] ?? 0) as num).toInt(),
        ownerApkUrl: (map['ownerApkUrl'] ?? '').toString(),
        laborApkUrl: (map['laborApkUrl'] ?? '').toString(),
        customerApkUrl: (map['customerApkUrl'] ?? '').toString(),
        notes: (map['notes'] ?? '').toString(),
      );
}

enum GateCheckStatus { onlineUpToDate, offline, updateRequired }

class GateCheckResult {
  const GateCheckResult({
    required this.status,
    this.manifest,
    this.message,
  });

  final GateCheckStatus status;
  final UpdateManifest? manifest;
  final String? message;
}

/// Enforces:
/// 1. **Internet-only operation** (verifies live HTTPS connectivity).
/// 2. **Automatic update checks on every launch, resume & periodic interval**
///    against GitHub Releases for `varchswagupta011-bot/Factory-app`.
class UpdateService {
  UpdateService._();
  static final UpdateService instance = UpdateService._();

  static const String repoOwner = 'varchswagupta011-bot';
  static const String repoName = 'Factory-app';

  /// Build number injected by GitHub Actions via `--dart-define=APP_BUILD_NUMBER=...`.
  static const int currentBuildNumber =
      int.fromEnvironment('APP_BUILD_NUMBER', defaultValue: 0);
  static const String currentVersion =
      String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');

  static const String _releaseManifestUrl =
      'https://github.com/$repoOwner/$repoName/releases/latest/download/version.json';
  static const String _releaseApiUrl =
      'https://api.github.com/repos/$repoOwner/$repoName/releases/latest';

  static const MethodChannel _updaterChannel =
      MethodChannel('com.visorfactory/updater');

  Future<bool> _hasLiveInternet() async {
    try {
      final ts = DateTime.now().millisecondsSinceEpoch;
      final res = await http
          .head(Uri.parse('https://api.github.com/zen?t=$ts'))
          .timeout(const Duration(seconds: 5));
      return res.statusCode >= 200 && res.statusCode < 500;
    } catch (_) {
      // Fallback probe in case GitHub zenith endpoint is slow.
      try {
        final res = await http
            .get(Uri.parse(_releaseApiUrl))
            .timeout(const Duration(seconds: 5));
        return res.statusCode >= 200 && res.statusCode < 500;
      } catch (_) {
        return false;
      }
    }
  }

  /// Checks internet AND compares installed build number against latest GitHub Release.
  Future<GateCheckResult> checkInternetAndUpdate() async {
    final ts = DateTime.now().millisecondsSinceEpoch;
    try {
      // On Web, GitHub API supports CORS reliably; on mobile, CDN release download
      // avoids REST API rate limits.
      final uri = kIsWeb
          ? Uri.parse('$_releaseApiUrl?t=$ts')
          : Uri.parse('$_releaseManifestUrl?t=$ts');

      final res = await http
          .get(uri, headers: const {'Cache-Control': 'no-cache'})
          .timeout(const Duration(seconds: 7));

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        UpdateManifest? manifest;

        if (kIsWeb && decoded.containsKey('tag_name')) {
          final tag = (decoded['tag_name'] ?? '').toString();
          final plusIdx = tag.indexOf('+');
          final ver = plusIdx == -1
              ? tag.replaceFirst('v', '')
              : tag.substring(1, plusIdx);
          final build = plusIdx == -1
              ? 0
              : (int.tryParse(tag.substring(plusIdx + 1)) ?? 0);
          manifest = UpdateManifest(
            version: ver,
            buildNumber: build,
            ownerApkUrl: '',
            laborApkUrl: '',
            customerApkUrl: '',
            notes: (decoded['body'] ?? '').toString(),
          );
        } else {
          manifest = UpdateManifest.fromJson(decoded);
        }

        if (manifest.buildNumber > currentBuildNumber) {
          return GateCheckResult(
            status: GateCheckStatus.updateRequired,
            manifest: manifest,
          );
        }
        return GateCheckResult(
          status: GateCheckStatus.onlineUpToDate,
          manifest: manifest,
        );
      }

      if (res.statusCode == 404) {
        // Connected to GitHub over live internet, just no release published yet.
        return const GateCheckResult(status: GateCheckStatus.onlineUpToDate);
      }

      final online = await _hasLiveInternet();
      if (!online) {
        return const GateCheckResult(
          status: GateCheckStatus.offline,
          message: 'No internet connection detected.',
        );
      }
      return const GateCheckResult(status: GateCheckStatus.onlineUpToDate);
    } catch (_) {
      final online = await _hasLiveInternet();
      if (!online) {
        return const GateCheckResult(
          status: GateCheckStatus.offline,
          message: 'Internet is required to use Vishnu Enterprises.',
        );
      }
      return const GateCheckResult(status: GateCheckStatus.onlineUpToDate);
    }
  }

  /// Downloads the target release APK with progress callbacks (0.0..1.0)
  /// and triggers Android's in-place APK installer.
  Future<void> downloadAndInstallApk({
    required UpdateManifest manifest,
    required AppTarget target,
    required void Function(double progress, String label) onProgress,
  }) async {
    if (kIsWeb) {
      throw UnsupportedError('On web, refresh your browser to load the latest build.');
    }

    final url = manifest.apkUrlFor(target);
    if (url.isEmpty) {
      throw StateError('Update download URL is missing for this app.');
    }

    onProgress(0.0, 'Connecting to update server...');
    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(url));
      final response = await client.send(request);
      if (response.statusCode != 200) {
        throw StateError('Download failed (HTTP ${response.statusCode}).');
      }

      final totalBytes = response.contentLength ?? 0;
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/visor-${target.name}-update.apk');
      final sink = file.openWrite();

      int received = 0;
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (totalBytes > 0) {
          final pct = (received / totalBytes).clamp(0.0, 1.0);
          final recvMb = (received / (1024 * 1024)).toStringAsFixed(1);
          final totalMb = (totalBytes / (1024 * 1024)).toStringAsFixed(1);
          onProgress(pct, 'Downloading $recvMb / $totalMb MB');
        } else {
          final recvMb = (received / (1024 * 1024)).toStringAsFixed(1);
          onProgress(0.0, 'Downloading $recvMb MB...');
        }
      }
      await sink.flush();
      await sink.close();

      onProgress(1.0, 'Opening installer...');
      await _updaterChannel.invokeMethod<bool>('installApk', {'path': file.path});
    } finally {
      client.close();
    }
  }
}
