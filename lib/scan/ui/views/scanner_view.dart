import 'package:flutter/material.dart';

import 'scanner_bottom_bar_view.dart';
import 'scanner_camera_status_view.dart';
import 'scanner_overlay_view.dart';
import 'scanner_top_hud_view.dart';

class ScannerView extends StatelessWidget {
  const ScannerView({
    super.key,
    required this.isCameraReady,
    required this.permissionDenied,
    this.errorMessage,
    this.cameraPreview,
    required this.laserAnimation,
    required this.hotelName,
    required this.isHotelDeskScope,
    this.liveNotice,
    required this.isCapturingPhoto,
    required this.showDocDetectedPill,
    required this.torchOn,
    required this.onOpenAppSettings,
    required this.onRetryInit,
    required this.onTapAccountPill,
    required this.onScanFromGallery,
    required this.onCapturePhoto,
    required this.onToggleTorch,
    required this.onOpenRecentScans,
  });

  final bool isCameraReady;
  final bool permissionDenied;
  final String? errorMessage;
  final Widget? cameraPreview;
  final Animation<double> laserAnimation;
  final String hotelName;
  final bool isHotelDeskScope;
  final String? liveNotice;
  final bool isCapturingPhoto;
  final bool showDocDetectedPill;
  final bool torchOn;
  final VoidCallback onOpenAppSettings;
  final VoidCallback onRetryInit;
  final VoidCallback onTapAccountPill;
  final VoidCallback onScanFromGallery;
  final VoidCallback onCapturePhoto;
  final VoidCallback onToggleTorch;
  final VoidCallback onOpenRecentScans;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1320),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (isCameraReady && cameraPreview != null)
            cameraPreview!
          else
            ScannerCameraStatusView(
              permissionDenied: permissionDenied,
              errorMessage: errorMessage,
              onOpenAppSettings: onOpenAppSettings,
              onRetryInit: onRetryInit,
            ),
          if (isCameraReady)
            ScannerOverlayView(laserAnimation: laserAnimation),
          ScannerTopHudView(
            hotelName: hotelName,
            isHotelDeskScope: isHotelDeskScope,
            liveNotice: liveNotice,
            onTapAccountPill: onTapAccountPill,
          ),
          ScannerBottomBarView(
            isCameraReady: isCameraReady,
            isCapturingPhoto: isCapturingPhoto,
            showDocDetectedPill: showDocDetectedPill,
            torchOn: torchOn,
            onScanFromGallery: onScanFromGallery,
            onCapturePhoto: onCapturePhoto,
            onToggleTorch: onToggleTorch,
            onOpenRecentScans: onOpenRecentScans,
          ),
        ],
      ),
    );
  }
}
