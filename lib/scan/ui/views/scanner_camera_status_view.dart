import 'package:flutter/material.dart';

class ScannerCameraStatusView extends StatelessWidget {
  const ScannerCameraStatusView({
    super.key,
    required this.permissionDenied,
    this.errorMessage,
    required this.onOpenAppSettings,
    required this.onRetryInit,
  });

  final bool permissionDenied;
  final String? errorMessage;
  final VoidCallback onOpenAppSettings;
  final VoidCallback onRetryInit;

  @override
  Widget build(BuildContext context) {
    if (permissionDenied) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.videocam_off_rounded,
                size: 64,
                color: Colors.white54,
              ),
              const SizedBox(height: 16),
              const Text(
                'VietSage Scan cần quyền Camera',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Cấp quyền camera để quét tự động QR, Mã vạch, CCCD, VNeID và Hộ chiếu.',
                style: TextStyle(color: Colors.white70),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onOpenAppSettings,
                icon: const Icon(Icons.settings_rounded),
                label: const Text('Mở cài đặt quyền'),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: onRetryInit,
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 56,
                color: Colors.amber,
              ),
              const SizedBox(height: 14),
              Text(
                errorMessage!,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
                textAlign: TextAlign.center,
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onRetryInit,
                child: const Text('Khởi động lại camera'),
              ),
            ],
          ),
        ),
      );
    }

    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: Color(0xFF2DD4BF)),
          SizedBox(height: 14),
          Text(
            'Đang mở camera quét trực tiếp...',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}
