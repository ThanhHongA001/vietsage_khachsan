import 'package:flutter/material.dart';

import 'theme/bp_drawables.dart';

class QrScannerOverlayView extends StatelessWidget {
  final bool isFlashOn;
  final VoidCallback onBackClick;
  final VoidCallback onToggleFlash;
  final VoidCallback onManualInputClick;

  const QrScannerOverlayView({
    super.key,
    required this.isFlashOn,
    required this.onBackClick,
    required this.onToggleFlash,
    required this.onManualInputClick,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Center(
          child: Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: 2.5),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: Colors.black45,
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: onBackClick,
                    icon: const Icon(BpDrawables.icArrowBack, color: Colors.white, size: 16),
                    label: const Text('Đóng', style: TextStyle(color: Colors.white)),
                  ),
                  const Expanded(
                    child: Text(
                      'Quét mã QR',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      isFlashOn ? BpDrawables.icFlashOff : BpDrawables.icFlash,
                      color: Colors.white,
                    ),
                    tooltip: isFlashOn ? 'Tắt Flash' : 'Bật Flash',
                    onPressed: onToggleFlash,
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
              color: Colors.black54,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Hướng camera về phía mã QR để quét',
                    style: TextStyle(color: Colors.white70, fontSize: 13.5),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: onManualInputClick,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white70),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    child: const Text('Dán hoặc nhập link QR thủ công'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
