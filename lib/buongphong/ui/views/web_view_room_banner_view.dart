import 'package:flutter/material.dart';

import 'theme/bp_colors.dart';

class WebViewRoomBannerView extends StatelessWidget {
  final String roomBannerText;
  final VoidCallback? onActionClick;

  const WebViewRoomBannerView({
    super.key,
    required this.roomBannerText,
    this.onActionClick,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: BpColors.amberLight,
      child: Row(
        children: [
          const Icon(Icons.room_service_rounded, color: BpColors.warning, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              roomBannerText,
              style: const TextStyle(
                color: Color(0xFF92400E),
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: onActionClick,
            style: ElevatedButton.styleFrom(
              backgroundColor: BpColors.brand,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(0, 32),
            ),
            child: const Text('Vào dọn phòng', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
