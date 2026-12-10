import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

Future<String> downloadApkToFile({
  required String url,
  required int buildNumber,
  void Function(int receivedBytes, int totalBytes)? onProgress,
}) async {
  final tempDir = await getTemporaryDirectory();
  final updatesDir = Directory('${tempDir.path}${Platform.pathSeparator}updates');
  if (!await updatesDir.exists()) {
    await updatesDir.create(recursive: true);
  }

  // Clean up old downloaded APKs so cache stays small.
  await for (final entity in updatesDir.list()) {
    if (entity is File &&
        (entity.path.endsWith('.apk') || entity.path.endsWith('.part'))) {
      try {
        await entity.delete();
      } catch (_) {}
    }
  }

  final finalPath =
      '${updatesDir.path}${Platform.pathSeparator}vietsage_khachsan_build_$buildNumber.apk';
  final partFile = File('$finalPath.part');
  final finalFile = File(finalPath);

  final client = http.Client();
  try {
    final request = http.Request('GET', Uri.parse(url));
    request.headers['User-Agent'] = 'vietsage_khachsan-auto-updater';
    final response = await client.send(request);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'Không thể tải bản cập nhật (HTTP ${response.statusCode})',
        uri: Uri.parse(url),
      );
    }

    final totalBytes = response.contentLength ?? -1;
    var receivedBytes = 0;
    final sink = partFile.openWrite();

    try {
      await for (final chunk in response.stream) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        onProgress?.call(receivedBytes, totalBytes);
      }
      await sink.flush();
    } finally {
      await sink.close();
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
  } finally {
    client.close();
  }
}
