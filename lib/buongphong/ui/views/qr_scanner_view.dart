import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'qr_scanner_overlay_view.dart';

class QrScannerView extends StatelessWidget {
  final MobileScannerController controller;
  final bool isFlashOn;
  final VoidCallback onBackClick;
  final VoidCallback onToggleFlash;
  final VoidCallback onManualInputClick;
  final void Function(BarcodeCapture capture) onDetect;

  const QrScannerView({
    super.key,
    required this.controller,
    required this.isFlashOn,
    required this.onBackClick,
    required this.onToggleFlash,
    required this.onManualInputClick,
    required this.onDetect,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          MobileScanner(
            controller: controller,
            onDetect: onDetect,
            errorBuilder: (context, error) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.videocam_off_rounded, color: Colors.white70, size: 48),
                      const SizedBox(height: 12),
                      const Text(
                        'Không thể khởi động camera.\nVui lòng cấp quyền camera trong Cài đặt.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white, fontSize: 14),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: onManualInputClick,
                        child: const Text('Nhập mã thủ công'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          QrScannerOverlayView(
            isFlashOn: isFlashOn,
            onBackClick: onBackClick,
            onToggleFlash: onToggleFlash,
            onManualInputClick: onManualInputClick,
          ),
        ],
      ),
    );
  }
}
