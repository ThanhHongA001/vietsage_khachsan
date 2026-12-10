import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'theme/bp_colors.dart';
import 'theme/bp_drawables.dart';
import 'web_view_error_view.dart';
import 'web_view_room_banner_view.dart';

class WebViewScreenView extends StatelessWidget {
  final WebViewController controller;
  final String title;
  final String subtitle;
  final int progress;
  final bool isLoading;
  final bool hasError;
  final String? roomBannerText;
  final VoidCallback onBackClick;
  final VoidCallback onRefreshClick;
  final VoidCallback onOpenExternalClick;
  final VoidCallback onRetryClick;
  final VoidCallback? onRoomBannerActionClick;

  const WebViewScreenView({
    super.key,
    required this.controller,
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.isLoading,
    required this.hasError,
    this.roomBannerText,
    required this.onBackClick,
    required this.onRefreshClick,
    required this.onOpenExternalClick,
    required this.onRetryClick,
    this.onRoomBannerActionClick,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BpColors.surface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: BpColors.brand,
        elevation: 2,
        leadingWidth: 80,
        leading: TextButton.icon(
          onPressed: onBackClick,
          icon: const Icon(BpDrawables.icArrowBack, size: 14),
          label: const Text('Đóng', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.bold,
                color: BpColors.textDark,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 11.5, color: BpColors.textMuted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(BpDrawables.icRefresh, color: BpColors.brand),
            tooltip: 'Tải lại',
            onPressed: onRefreshClick,
          ),
          IconButton(
            icon: const Icon(Icons.open_in_browser_rounded, color: BpColors.brand),
            tooltip: 'Mở trình duyệt ngoài',
            onPressed: onOpenExternalClick,
          ),
        ],
        bottom: isLoading && progress < 100
            ? PreferredSize(
                preferredSize: const Size.fromHeight(2),
                child: LinearProgressIndicator(
                  value: progress / 100.0,
                  backgroundColor: Colors.transparent,
                  valueColor: const AlwaysStoppedAnimation<Color>(BpColors.brand),
                  minHeight: 2,
                ),
              )
            : null,
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: controller),
          if (roomBannerText != null && roomBannerText!.isNotEmpty)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: WebViewRoomBannerView(
                roomBannerText: roomBannerText!,
                onActionClick: onRoomBannerActionClick,
              ),
            ),
          if (hasError)
            WebViewErrorView(onRetryClick: onRetryClick),
        ],
      ),
    );
  }
}
