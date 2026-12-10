import 'package:flutter/material.dart';

import 'auto_update_service.dart';

enum _UpdateStage {
  downloading,
  needPermission,
  installing,
  nonAndroidNotice,
  error,
}

class AutoUpdateDialog extends StatefulWidget {
  const AutoUpdateDialog({
    super.key,
    required this.service,
    required this.currentVersion,
    required this.currentBuild,
    required this.updateInfo,
    this.preDownloadedApkPath,
  });

  final AutoUpdateService service;
  final String currentVersion;
  final int currentBuild;
  final UpdateInfo updateInfo;
  final String? preDownloadedApkPath;

  static Future<void> show(
    BuildContext context, {
    required AutoUpdateService service,
    required String currentVersion,
    required int currentBuild,
    required UpdateInfo updateInfo,
    String? preDownloadedApkPath,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AutoUpdateDialog(
        service: service,
        currentVersion: currentVersion,
        currentBuild: currentBuild,
        updateInfo: updateInfo,
        preDownloadedApkPath: preDownloadedApkPath,
      ),
    );
  }

  static bool _isSilentRunning = false;
  static bool _isManualChecking = false;
  static bool _isShowing = false;
  static int? _lastPromptedBuild;

  /// Checks GitHub Releases for a newer version.
  ///
  /// When [silentIfLatest] is `true` (automatic background check):
  /// - Downloads the APK completely silently in the background with no UI
  ///   interruption so non-technical users can keep working normally.
  /// - Once downloaded, opens Android's 1-tap update prompt directly if
  ///   install permission is already granted; otherwise shows a minimal
  ///   permission dialog with only the version number (`vX.Y.Z`).
  static Future<void> checkAndShow(
    BuildContext context, {
    bool silentIfLatest = false,
  }) async {
    if (_isShowing) return;
    if (silentIfLatest) {
      if (_isSilentRunning) return;
      _isSilentRunning = true;
    } else {
      if (_isManualChecking) return;
      _isManualChecking = true;
    }

    try {
      final service = AutoUpdateService.instance;
      final result = await service.checkForUpdate();
      if (!context.mounted) return;

      if (result.updateAvailable && result.remoteUpdate != null) {
        final update = result.remoteUpdate!;

        if (silentIfLatest) {
          if (!service.isAndroidPlatform) return;
          if (_lastPromptedBuild == update.buildNumber) return;

          // 1. Silently download APK in background (4-connection parallel).
          final apkPath = await service.downloadApk(update);
          if (!context.mounted || _isShowing) return;

          _lastPromptedBuild = update.buildNumber;
          final canInstall = await service.canInstallPackages();
          if (!context.mounted || _isShowing) return;

          if (canInstall) {
            // 2a. Already permitted: open Android's 1-tap updater directly.
            await service.installApk(apkPath);
            return;
          }

          // 2b. First time on this phone: ask user once to enable install permission.
          _isShowing = true;
          try {
            await show(
              context,
              service: service,
              currentVersion: result.currentVersion,
              currentBuild: result.currentBuild,
              updateInfo: update,
              preDownloadedApkPath: apkPath,
            );
          } finally {
            _isShowing = false;
          }
          return;
        }

        // Manual check triggered by user button.
        _isShowing = true;
        try {
          await show(
            context,
            service: service,
            currentVersion: result.currentVersion,
            currentBuild: result.currentBuild,
            updateInfo: update,
          );
        } finally {
          _isShowing = false;
        }
      } else if (!silentIfLatest) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Ứng dụng đang ở phiên bản mới nhất (v${result.currentVersion})',
            ),
          ),
        );
      }
    } catch (e) {
      if (!silentIfLatest && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể kiểm tra cập nhật: $e')),
        );
      }
    } finally {
      if (silentIfLatest) {
        _isSilentRunning = false;
      } else {
        _isManualChecking = false;
      }
    }
  }

  @override
  State<AutoUpdateDialog> createState() => _AutoUpdateDialogState();
}

class _AutoUpdateDialogState extends State<AutoUpdateDialog>
    with WidgetsBindingObserver {
  _UpdateStage _stage = _UpdateStage.downloading;
  int _receivedBytes = 0;
  int _totalBytes = -1;
  String? _downloadedApkPath;
  String? _errorMessage;
  bool _waitingForPermissionReturn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!widget.service.isAndroidPlatform) {
      _stage = _UpdateStage.nonAndroidNotice;
    } else if (widget.preDownloadedApkPath != null) {
      _downloadedApkPath = widget.preDownloadedApkPath;
      _stage = _UpdateStage.needPermission;
    } else {
      _startAutoDownloadAndInstall();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _waitingForPermissionReturn &&
        _downloadedApkPath != null) {
      _waitingForPermissionReturn = false;
      _tryInstallDownloadedApk();
    }
  }

  Future<void> _startAutoDownloadAndInstall() async {
    setState(() {
      _stage = _UpdateStage.downloading;
      _receivedBytes = 0;
      _totalBytes = -1;
      _errorMessage = null;
    });

    try {
      final path = await widget.service.downloadApk(
        widget.updateInfo,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _receivedBytes = received;
            _totalBytes = total;
          });
        },
      );
      if (!mounted) return;
      _downloadedApkPath = path;
      await _tryInstallDownloadedApk();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _stage = _UpdateStage.error;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _tryInstallDownloadedApk() async {
    final apkPath = _downloadedApkPath;
    if (apkPath == null) return;

    try {
      final canInstall = await widget.service.canInstallPackages();
      if (!mounted) return;

      if (!canInstall) {
        setState(() {
          _stage = _UpdateStage.needPermission;
        });
        return;
      }

      setState(() {
        _stage = _UpdateStage.installing;
      });
      await widget.service.installApk(apkPath);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _stage = _UpdateStage.error;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _requestInstallPermission() async {
    _waitingForPermissionReturn = true;
    await widget.service.openInstallPermissionSettings();
  }

  String _formatMegabytes(int bytes) {
    return (bytes / (1024 * 1024)).toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final progress = _totalBytes > 0
        ? (_receivedBytes / _totalBytes).clamp(0.0, 1.0)
        : null;
    final percentText = progress != null
        ? '${(progress * 100).toStringAsFixed(0)}%'
        : 'Đang tải...';

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.system_update, color: Color(0xFF0F766E)),
          const SizedBox(width: 8),
          Expanded(
            child: Text('Cập nhật ${widget.updateInfo.displayVersion}'),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Phiên bản mới: ${widget.updateInfo.displayVersion}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 14),
          if (_stage == _UpdateStage.downloading) ...[
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 8),
            Text(
              _totalBytes > 0
                  ? '$percentText (${_formatMegabytes(_receivedBytes)} / ${_formatMegabytes(_totalBytes)} MB)'
                  : 'Đã tải ${_formatMegabytes(_receivedBytes)} MB...',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ] else if (_stage == _UpdateStage.needPermission) ...[
            const Text(
              'Bản cập nhật đã sẵn sàng. Bấm nút bên dưới và bật "Cho phép từ nguồn này" để cài đặt.',
            ),
          ] else if (_stage == _UpdateStage.installing) ...[
            const Text(
              'Bấm "Cập nhật" trên màn hình cài đặt để hoàn tất.',
            ),
          ] else if (_stage == _UpdateStage.nonAndroidNotice) ...[
            Text(
              'Đã có phiên bản ${widget.updateInfo.displayVersion}. Tự động cài đặt APK chỉ hỗ trợ trên Android.',
            ),
          ] else if (_stage == _UpdateStage.error) ...[
            Text(
              'Không thể tải bản cập nhật. Vui lòng thử lại.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            if (_errorMessage != null && _errorMessage!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                _errorMessage!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ],
      ),
      actions: [
        if (_stage == _UpdateStage.needPermission)
          FilledButton(
            onPressed: _requestInstallPermission,
            child: const Text('Cho phép & Cập nhật'),
          ),
        if (_stage == _UpdateStage.installing)
          FilledButton(
            onPressed: _tryInstallDownloadedApk,
            child: const Text('Cài đặt lại'),
          ),
        if (_stage == _UpdateStage.error)
          FilledButton(
            onPressed: _startAutoDownloadAndInstall,
            child: const Text('Thử lại'),
          ),
        if (_stage != _UpdateStage.downloading)
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Đóng'),
          ),
      ],
    );
  }
}
