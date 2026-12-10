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
  });

  final AutoUpdateService service;
  final String currentVersion;
  final int currentBuild;
  final UpdateInfo updateInfo;

  static Future<void> show(
    BuildContext context, {
    required AutoUpdateService service,
    required String currentVersion,
    required int currentBuild,
    required UpdateInfo updateInfo,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AutoUpdateDialog(
        service: service,
        currentVersion: currentVersion,
        currentBuild: currentBuild,
        updateInfo: updateInfo,
      ),
    );
  }

  static bool _isChecking = false;
  static bool _isShowing = false;

  static Future<void> checkAndShow(
    BuildContext context, {
    bool silentIfLatest = false,
  }) async {
    if (_isChecking || _isShowing) return;
    _isChecking = true;
    try {
      final service = AutoUpdateService.instance;
      final result = await service.checkForUpdate();
      if (!context.mounted) return;
      if (result.updateAvailable && result.remoteUpdate != null) {
        _isShowing = true;
        try {
          await show(
            context,
            service: service,
            currentVersion: result.currentVersion,
            currentBuild: result.currentBuild,
            updateInfo: result.remoteUpdate!,
          );
        } finally {
          _isShowing = false;
        }
      } else if (!silentIfLatest) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Ứng dụng đang ở phiên bản mới nhất (v${result.currentVersion} - Build ${result.currentBuild})',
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
      _isChecking = false;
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
    if (widget.service.isAndroidPlatform) {
      _startAutoDownloadAndInstall();
    } else {
      _stage = _UpdateStage.nonAndroidNotice;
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
      title: const Row(
        children: [
          Icon(Icons.system_update, color: Colors.deepPurple),
          SizedBox(width: 8),
          Expanded(child: Text('Đang tự động cập nhật')),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hiện tại: v${widget.currentVersion} (Build ${widget.currentBuild})\n'
            'Bản mới: ${widget.updateInfo.displayVersion}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (widget.updateInfo.changelog.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Nội dung cập nhật:',
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 120),
              child: SingleChildScrollView(
                child: Text(
                  widget.updateInfo.changelog,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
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
              'Đã tải xong bản cập nhật. Vui lòng bật quyền '
              '"Cho phép từ nguồn này" trong Cài đặt để Android cài bản mới.',
            ),
          ] else if (_stage == _UpdateStage.installing) ...[
            const Text(
              'Đã mở trình cài đặt Android. Xác nhận "Cập nhật" để hoàn tất.',
            ),
          ] else if (_stage == _UpdateStage.nonAndroidNotice) ...[
            const Text(
              'Đã phát hiện bản cập nhật mới trên GitHub Releases. '
              'Tính năng tự động tải và cài đặt APK hoạt động trên thiết bị Android.',
            ),
          ] else if (_stage == _UpdateStage.error) ...[
            Text(
              'Lỗi cập nhật: ${_errorMessage ?? "Không xác định"}',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        if (_stage == _UpdateStage.needPermission)
          FilledButton(
            onPressed: _requestInstallPermission,
            child: const Text('Mở Cài đặt cấp quyền'),
          ),
        if (_stage == _UpdateStage.installing)
          FilledButton(
            onPressed: _tryInstallDownloadedApk,
            child: const Text('Mở lại trình cài đặt'),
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
