import 'package:flutter/material.dart';

import 'scanner_bottom_action_item_view.dart';

class ScannerBottomBarView extends StatelessWidget {
  const ScannerBottomBarView({
    super.key,
    required this.isCameraReady,
    required this.isCapturingPhoto,
    required this.showDocDetectedPill,
    required this.torchOn,
    required this.onScanFromGallery,
    required this.onCapturePhoto,
    required this.onToggleTorch,
    required this.onOpenRecentScans,
  });

  final bool isCameraReady;
  final bool isCapturingPhoto;
  final bool showDocDetectedPill;
  final bool torchOn;
  final VoidCallback onScanFromGallery;
  final VoidCallback onCapturePhoto;
  final VoidCallback onToggleTorch;
  final VoidCallback onOpenRecentScans;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Positioned(
      left: 16,
      right: 16,
      bottom: bottomInset + 16,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isCapturingPhoto || showDocDetectedPill) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFF2DD4BF).withValues(alpha: 0.55),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isCapturingPhoto)
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF2DD4BF),
                      ),
                    )
                  else
                    const Icon(
                      Icons.camera_alt_rounded,
                      size: 15,
                      color: Color(0xFF2DD4BF),
                    ),
                  const SizedBox(width: 8),
                  Text(
                    isCapturingPhoto
                        ? 'Đang chụp & lưu ảnh giấy tờ...'
                        : 'Phát hiện giấy tờ • Giữ yên để tự chụp...',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.64),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.16),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(
                  child: ScannerBottomActionItemView(
                    icon: Icons.photo_library_rounded,
                    label: 'Thư viện',
                    onTap: onScanFromGallery,
                  ),
                ),
                Expanded(
                  child: ScannerBottomActionItemView(
                    icon: Icons.camera_alt_rounded,
                    label: isCapturingPhoto ? 'Đang chụp' : 'Chụp ảnh',
                    active: isCapturingPhoto,
                    onTap: (isCameraReady && !isCapturingPhoto)
                        ? onCapturePhoto
                        : null,
                  ),
                ),
                Expanded(
                  child: ScannerBottomActionItemView(
                    icon: torchOn
                        ? Icons.flash_on_rounded
                        : Icons.flash_off_rounded,
                    label: torchOn ? 'Tắt flash' : 'Đèn flash',
                    active: torchOn,
                    onTap: isCameraReady ? onToggleTorch : null,
                  ),
                ),
                Expanded(
                  child: ScannerBottomActionItemView(
                    icon: Icons.qr_code_2_rounded,
                    label: 'QR gần đây',
                    onTap: onOpenRecentScans,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
