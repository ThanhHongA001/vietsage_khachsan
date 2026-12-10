import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

import 'apk_storage_stub.dart'
    if (dart.library.io) 'apk_storage_io.dart'
    as apk_storage;

class UpdateInfo {
  const UpdateInfo({
    required this.versionName,
    required this.buildNumber,
    required this.tagName,
    required this.apkUrl,
    required this.changelog,
    this.publishedAt,
  });

  final String versionName;
  final int buildNumber;
  final String tagName;
  final String apkUrl;
  final String changelog;
  final String? publishedAt;

  String get displayVersion => 'v$versionName';

  factory UpdateInfo.fromManifestJson(Map<String, dynamic> json) {
    final buildNumber = json['buildNumber'] is int
        ? json['buildNumber'] as int
        : int.tryParse('${json['buildNumber'] ?? ''}') ?? 0;

    return UpdateInfo(
      versionName: (json['versionName'] as String? ?? '1.0.0').trim(),
      buildNumber: buildNumber,
      tagName: (json['tagName'] as String? ?? 'build-$buildNumber').trim(),
      apkUrl: (json['apkUrl'] as String? ?? '').trim(),
      changelog: (json['changelog'] as String? ?? 'Bản cập nhật mới từ GitHub.')
          .trim(),
      publishedAt: json['publishedAt'] as String?,
    );
  }

  static UpdateInfo? fromGithubReleaseJson(Map<String, dynamic> json) {
    final assets = json['assets'];
    String? apkUrl;
    if (assets is List) {
      for (final asset in assets) {
        if (asset is Map<String, dynamic>) {
          final name = (asset['name'] as String? ?? '').toLowerCase();
          final url = asset['browser_download_url'] as String? ?? '';
          if (name.endsWith('.apk') && url.isNotEmpty) {
            apkUrl = url;
            break;
          }
        }
      }
    }
    if (apkUrl == null || apkUrl.isEmpty) return null;

    final tagName = (json['tag_name'] as String? ?? '').trim();
    final parsed = parseVersionFromTag(tagName);
    final body = (json['body'] as String? ?? '').trim();

    return UpdateInfo(
      versionName: parsed.versionName,
      buildNumber: parsed.buildNumber,
      tagName: tagName,
      apkUrl: apkUrl,
      changelog: body.isNotEmpty ? body : 'Bản cập nhật mới từ GitHub.',
      publishedAt: json['published_at'] as String?,
    );
  }

  static ({String versionName, int buildNumber}) parseVersionFromTag(
    String tag,
  ) {
    // Supports tags like: v1.0.0-build.101, v1.0.0+101, build-101
    final match = RegExp(
      r'^v?(\d+\.\d+\.\d+)(?:[+\-](?:build\.?)?(\d+))?$',
    ).firstMatch(tag);
    if (match != null) {
      return (
        versionName: match.group(1) ?? '1.0.0',
        buildNumber: int.tryParse(match.group(2) ?? '') ?? 0,
      );
    }
    final digits = RegExp(r'(\d+)$').firstMatch(tag);
    return (
      versionName: '1.0.0',
      buildNumber: int.tryParse(digits?.group(1) ?? '') ?? 0,
    );
  }
}

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.currentVersion,
    required this.currentBuild,
    required this.updateAvailable,
    this.remoteUpdate,
  });

  final String currentVersion;
  final int currentBuild;
  final bool updateAvailable;
  final UpdateInfo? remoteUpdate;
}

class AutoUpdateService {
  AutoUpdateService({
    this.githubOwner = 'ThanhHongA001',
    this.githubRepo = 'vietsage_khachsan',
    this.httpClient,
  });

  static final AutoUpdateService instance = AutoUpdateService();

  static const MethodChannel _channel = MethodChannel(
    'com.example.vietsage_khachsan/auto_update',
  );

  final String githubOwner;
  final String githubRepo;
  final http.Client? httpClient;

  String get repoUrl => 'https://github.com/$githubOwner/$githubRepo';

  String get _manifestUrl =>
      'https://github.com/$githubOwner/$githubRepo/releases/latest/download/update.json';

  String get _githubApiLatestUrl =>
      'https://api.github.com/repos/$githubOwner/$githubRepo/releases/latest';

  bool get isAndroidPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<({String version, int buildNumber})> getCurrentAppVersion() async {
    final info = await PackageInfo.fromPlatform();
    return (
      version: info.version,
      buildNumber: int.tryParse(info.buildNumber) ?? 0,
    );
  }

  Future<UpdateCheckResult> checkForUpdate() async {
    final current = await getCurrentAppVersion();
    final remote = await fetchLatestUpdateInfo();

    if (remote == null || remote.apkUrl.isEmpty) {
      return UpdateCheckResult(
        currentVersion: current.version,
        currentBuild: current.buildNumber,
        updateAvailable: false,
      );
    }

    final isNewer = isRemoteNewer(
      currentVersion: current.version,
      currentBuild: current.buildNumber,
      remoteVersion: remote.versionName,
      remoteBuild: remote.buildNumber,
    );

    return UpdateCheckResult(
      currentVersion: current.version,
      currentBuild: current.buildNumber,
      updateAvailable: isNewer,
      remoteUpdate: remote,
    );
  }

  static bool isRemoteNewer({
    required String currentVersion,
    required int currentBuild,
    required String remoteVersion,
    required int remoteBuild,
  }) {
    if (remoteBuild > 0 && currentBuild > 0 && remoteBuild != currentBuild) {
      return remoteBuild > currentBuild;
    }
    return compareSemver(remoteVersion, currentVersion) > 0;
  }

  static int compareSemver(String a, String b) {
    final partsA = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final partsB = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final length = partsA.length > partsB.length ? partsA.length : partsB.length;
    for (var i = 0; i < length; i++) {
      final va = i < partsA.length ? partsA[i] : 0;
      final vb = i < partsB.length ? partsB[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }

  Future<UpdateInfo?> fetchLatestUpdateInfo() async {
    final client = httpClient ?? http.Client();
    final shouldClose = httpClient == null;
    try {
      // Primary: direct update.json from latest release (no GitHub API rate limit).
      final cacheBuster = DateTime.now().millisecondsSinceEpoch;
      final manifestResp = await client
          .get(
            Uri.parse('$_manifestUrl?t=$cacheBuster'),
            headers: const {'User-Agent': 'vietsage_khachsan-auto-updater'},
          )
          .timeout(const Duration(seconds: 15));

      if (manifestResp.statusCode == 200) {
        final decoded = jsonDecode(manifestResp.body);
        if (decoded is Map<String, dynamic>) {
          final info = UpdateInfo.fromManifestJson(decoded);
          if (info.apkUrl.isNotEmpty) return info;
        }
      }

      // Fallback: GitHub Releases API.
      final apiResp = await client
          .get(
            Uri.parse(_githubApiLatestUrl),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'vietsage_khachsan-auto-updater',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (apiResp.statusCode == 200) {
        final decoded = jsonDecode(apiResp.body);
        if (decoded is Map<String, dynamic>) {
          return UpdateInfo.fromGithubReleaseJson(decoded);
        }
      }
      return null;
    } finally {
      if (shouldClose) client.close();
    }
  }

  Future<String>? _activeDownloadFuture;
  int? _activeDownloadBuild;
  final List<void Function(int receivedBytes, int totalBytes)>
      _progressListeners = [];

  Future<String> downloadApk(
    UpdateInfo update, {
    void Function(int receivedBytes, int totalBytes)? onProgress,
  }) {
    if (onProgress != null) {
      _progressListeners.add(onProgress);
    }

    final inFlight = _activeDownloadFuture;
    if (inFlight != null && _activeDownloadBuild == update.buildNumber) {
      return inFlight.whenComplete(() {
        if (onProgress != null) {
          _progressListeners.remove(onProgress);
        }
      });
    }

    final future = apk_storage.downloadApkToFile(
      url: update.apkUrl,
      buildNumber: update.buildNumber,
      onProgress: (received, total) {
        for (final listener in List.of(_progressListeners)) {
          listener(received, total);
        }
      },
    );
    _activeDownloadFuture = future;
    _activeDownloadBuild = update.buildNumber;
    future.whenComplete(() {
      if (identical(_activeDownloadFuture, future)) {
        _activeDownloadFuture = null;
        _activeDownloadBuild = null;
        _progressListeners.clear();
      }
    });
    return future;
  }

  Future<bool> canInstallPackages() async {
    if (!isAndroidPlatform) return false;
    final granted = await _channel.invokeMethod<bool>('canInstallPackages');
    return granted ?? false;
  }

  Future<void> openInstallPermissionSettings() async {
    if (!isAndroidPlatform) return;
    await _channel.invokeMethod<void>('openInstallPermissionSettings');
  }

  Future<void> installApk(String filePath) async {
    if (!isAndroidPlatform) {
      throw UnsupportedError('Tự động cài đặt APK chỉ hỗ trợ trên Android.');
    }
    await _channel.invokeMethod<void>('installApk', {'filePath': filePath});
  }

  Future<String?> saveImageToGallery(String path, {String? fileName}) async {
    if (!isAndroidPlatform) return null;
    return _channel.invokeMethod<String>('saveImageToGallery', {
      'path': path,
      'fileName': ?fileName,
    });
  }
}
