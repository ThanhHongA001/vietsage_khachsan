Future<String> downloadApkToFile({
  required String url,
  required int buildNumber,
  void Function(int receivedBytes, int totalBytes)? onProgress,
}) {
  throw UnsupportedError('APK download is only supported on Android.');
}
