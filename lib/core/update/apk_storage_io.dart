import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

const String _kUserAgent = 'vietsage_khachsan-auto-updater';
const int _kParallelConnections = 4;
const int _kMinParallelBytes = 2 * 1024 * 1024; // 2 MB
const Duration _kConnectTimeout = Duration(seconds: 20);
const Duration _kChunkTimeout = Duration(minutes: 4);

/// Downloads the APK for [buildNumber] into temporary cache, using multi-stream
/// HTTP Range requests when supported (significantly faster for GitHub CDN),
/// and reuses an already-downloaded valid APK for the same [buildNumber].
Future<String> downloadApkToFile({
  required String url,
  required int buildNumber,
  void Function(int receivedBytes, int totalBytes)? onProgress,
}) async {
  final tempDir = await getTemporaryDirectory();
  final updatesDir =
      Directory('${tempDir.path}${Platform.pathSeparator}updates');
  if (!await updatesDir.exists()) {
    await updatesDir.create(recursive: true);
  }

  final fileName = 'vietsage_khachsan_build_$buildNumber.apk';
  final finalPath = '${updatesDir.path}${Platform.pathSeparator}$fileName';
  final partFile = File('$finalPath.part');
  final finalFile = File(finalPath);

  // Clean up old builds while preserving current build cache if present.
  await for (final entity in updatesDir.list()) {
    if (entity is File) {
      final isCurrentFinal = entity.path == finalPath;
      if (!isCurrentFinal &&
          (entity.path.endsWith('.apk') || entity.path.endsWith('.part'))) {
        try {
          await entity.delete();
        } catch (_) {}
      }
    }
  }

  final probe = await _probeDownloadTarget(url);

  // Reuse already-downloaded APK if its exact size matches (instant install).
  if (await finalFile.exists()) {
    final existingLen = await finalFile.length();
    final sizeMatches = probe.totalBytes > 0
        ? existingLen == probe.totalBytes
        : existingLen > 1024 * 1024;
    if (sizeMatches) {
      onProgress?.call(existingLen, existingLen);
      return finalFile.path;
    }
    try {
      await finalFile.delete();
    } catch (_) {}
  }

  try {
    if (probe.supportsRanges && probe.totalBytes >= _kMinParallelBytes) {
      try {
        await _downloadParallelRanges(
          uri: probe.resolvedUri,
          totalBytes: probe.totalBytes,
          partFile: partFile,
          onProgress: onProgress,
        );
      } catch (_) {
        // Clean fallback to single-stream download if CDN rejects a range chunk.
        if (await partFile.exists()) {
          try {
            await partFile.delete();
          } catch (_) {}
        }
        await _downloadSingleStream(
          uri: probe.resolvedUri,
          partFile: partFile,
          onProgress: onProgress,
        );
      }
    } else {
      await _downloadSingleStream(
        uri: probe.resolvedUri,
        partFile: partFile,
        onProgress: onProgress,
      );
    }

    if (await finalFile.exists()) {
      await finalFile.delete();
    }
    await partFile.rename(finalFile.path);
    return finalFile.path;
  } catch (_) {
    if (await partFile.exists()) {
      try {
        await partFile.delete();
      } catch (_) {}
    }
    rethrow;
  }
}

class _DownloadProbe {
  const _DownloadProbe({
    required this.resolvedUri,
    required this.totalBytes,
    required this.supportsRanges,
  });

  final Uri resolvedUri;
  final int totalBytes;
  final bool supportsRanges;
}

/// Resolves redirects (e.g. GitHub Release -> signed CDN URL) and detects
/// total size + byte-range support using a 1-byte Range probe.
Future<_DownloadProbe> _probeDownloadTarget(String url) async {
  final initialUri = Uri.parse(url);
  final client = HttpClient()..connectionTimeout = _kConnectTimeout;
  try {
    final resolved = await _resolveFinalUri(client, initialUri);
    final req = await client.getUrl(resolved);
    req.followRedirects = true;
    req.headers.set(HttpHeaders.userAgentHeader, _kUserAgent);
    req.headers.set(HttpHeaders.rangeHeader, 'bytes=0-0');

    final resp = await req.close().timeout(_kConnectTimeout);
    final status = resp.statusCode;
    final contentRange = resp.headers.value(HttpHeaders.contentRangeHeader);
    final contentLength = resp.contentLength;
    await resp.drain<void>();

    if (status == HttpStatus.partialContent && contentRange != null) {
      // Example: "bytes 0-0/48671234"
      final match = RegExp(r'/(\d+)$').firstMatch(contentRange.trim());
      final total = int.tryParse(match?.group(1) ?? '') ?? -1;
      if (total > 0) {
        return _DownloadProbe(
          resolvedUri: resolved,
          totalBytes: total,
          supportsRanges: true,
        );
      }
    }

    if (status >= 200 && status < 300) {
      return _DownloadProbe(
        resolvedUri: resolved,
        totalBytes: contentLength,
        supportsRanges: false,
      );
    }

    return _DownloadProbe(
      resolvedUri: resolved,
      totalBytes: -1,
      supportsRanges: false,
    );
  } catch (_) {
    return _DownloadProbe(
      resolvedUri: initialUri,
      totalBytes: -1,
      supportsRanges: false,
    );
  } finally {
    client.close(force: true);
  }
}

Future<Uri> _resolveFinalUri(HttpClient client, Uri startUri) async {
  var current = startUri;
  for (var hop = 0; hop < 6; hop++) {
    final req = await client.openUrl('HEAD', current);
    req.followRedirects = false;
    req.headers.set(HttpHeaders.userAgentHeader, _kUserAgent);
    final resp = await req.close().timeout(_kConnectTimeout);
    final location = resp.headers.value(HttpHeaders.locationHeader);
    await resp.drain<void>();

    if (resp.statusCode >= 300 &&
        resp.statusCode < 400 &&
        location != null &&
        location.isNotEmpty) {
      current = current.resolve(location);
      continue;
    }
    break;
  }
  return current;
}

Future<void> _downloadParallelRanges({
  required Uri uri,
  required int totalBytes,
  required File partFile,
  void Function(int receivedBytes, int totalBytes)? onProgress,
}) async {
  final chunkBytes = List<int>.filled(_kParallelConnections, 0);
  var lastEmitMs = 0;

  void reportProgress({bool force = false}) {
    if (onProgress == null) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (!force && nowMs - lastEmitMs < 150) return;
    lastEmitMs = nowMs;
    var sum = 0;
    for (final v in chunkBytes) {
      sum += v;
    }
    onProgress(sum.clamp(0, totalBytes), totalBytes);
  }

  final sliceSize = (totalBytes / _kParallelConnections).ceil();
  final sliceFiles = <File>[];
  final futures = <Future<void>>[];

  try {
    for (var i = 0; i < _kParallelConnections; i++) {
      final start = i * sliceSize;
      if (start >= totalBytes) break;
      final end = ((i + 1) * sliceSize - 1).clamp(start, totalBytes - 1);
      final workerIndex = i;
      final sliceFile = File('${partFile.path}.chunk$i');
      sliceFiles.add(sliceFile);

      futures.add(
        _downloadRangeWithRetry(
          uri: uri,
          sliceFile: sliceFile,
          start: start,
          end: end,
          onBytes: (written) {
            chunkBytes[workerIndex] = written;
            reportProgress();
          },
        ),
      );
    }

    await Future.wait(futures);
    reportProgress(force: true);

    // Merge slices sequentially into partFile.
    final outSink = partFile.openWrite();
    try {
      for (final sliceFile in sliceFiles) {
        await outSink.addStream(sliceFile.openRead());
      }
      await outSink.flush();
    } finally {
      await outSink.close();
    }

    final mergedLen = await partFile.length();
    if (mergedLen != totalBytes) {
      throw HttpException(
        'Kích thước file ghép không khớp ($mergedLen/$totalBytes bytes)',
        uri: uri,
      );
    }
  } finally {
    for (final sliceFile in sliceFiles) {
      if (await sliceFile.exists()) {
        try {
          await sliceFile.delete();
        } catch (_) {}
      }
    }
  }
}

Future<void> _downloadRangeWithRetry({
  required Uri uri,
  required File sliceFile,
  required int start,
  required int end,
  required void Function(int writtenBytes) onBytes,
}) async {
  Object? lastError;
  for (var attempt = 0; attempt < 3; attempt++) {
    final client = HttpClient()..connectionTimeout = _kConnectTimeout;
    IOSink? sink;
    try {
      final req = await client.getUrl(uri);
      req.followRedirects = true;
      req.headers.set(HttpHeaders.userAgentHeader, _kUserAgent);
      req.headers.set(HttpHeaders.rangeHeader, 'bytes=$start-$end');

      final resp = await req.close().timeout(_kConnectTimeout);
      if (resp.statusCode != HttpStatus.partialContent) {
        await resp.drain<void>();
        throw HttpException(
          'Máy chủ không hỗ trợ tải phân mảnh (HTTP ${resp.statusCode})',
          uri: uri,
        );
      }

      sink = sliceFile.openWrite();
      var written = 0;
      await for (final data in resp.timeout(_kChunkTimeout)) {
        sink.add(data);
        written += data.length;
        onBytes(written);
      }
      await sink.flush();
      await sink.close();
      sink = null;

      final expected = end - start + 1;
      if (written != expected) {
        throw HttpException(
          'Thiếu dữ liệu phân mảnh ($written/$expected bytes)',
          uri: uri,
        );
      }
      return;
    } catch (e) {
      lastError = e;
      onBytes(0);
    } finally {
      try {
        await sink?.close();
      } catch (_) {}
      client.close(force: true);
    }
  }
  throw lastError ?? HttpException('Không thể tải bản cập nhật', uri: uri);
}

Future<void> _downloadSingleStream({
  required Uri uri,
  required File partFile,
  void Function(int receivedBytes, int totalBytes)? onProgress,
}) async {
  final client = HttpClient()..connectionTimeout = _kConnectTimeout;
  try {
    final req = await client.getUrl(uri);
    req.followRedirects = true;
    req.headers.set(HttpHeaders.userAgentHeader, _kUserAgent);

    final resp = await req.close().timeout(_kConnectTimeout);
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      await resp.drain<void>();
      throw HttpException(
        'Không thể tải bản cập nhật (HTTP ${resp.statusCode})',
        uri: uri,
      );
    }

    final totalBytes = resp.contentLength;
    var receivedBytes = 0;
    var lastEmitMs = 0;
    final sink = partFile.openWrite();

    try {
      await for (final chunk in resp.timeout(_kChunkTimeout)) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        if (onProgress != null) {
          final nowMs = DateTime.now().millisecondsSinceEpoch;
          if (nowMs - lastEmitMs >= 150) {
            lastEmitMs = nowMs;
            onProgress(receivedBytes, totalBytes);
          }
        }
      }
      await sink.flush();
      onProgress?.call(receivedBytes, totalBytes);
    } finally {
      await sink.close();
    }
  } finally {
    client.close(force: true);
  }
}
