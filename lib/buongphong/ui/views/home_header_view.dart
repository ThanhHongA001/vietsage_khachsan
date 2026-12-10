import 'package:flutter/material.dart';

import 'theme/bp_colors.dart';
import 'theme/bp_drawables.dart';
import 'theme/bp_strings.dart';

class HomeHeaderView extends StatelessWidget {
  final String hotelName;
  final String staffSubtitle;
  final VoidCallback onProfileClick;
  final VoidCallback onScanQrClick;

  const HomeHeaderView({
    super.key,
    required this.hotelName,
    required this.staffSubtitle,
    required this.onProfileClick,
    required this.onScanQrClick,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: BpColors.brand,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Row(
            children: [
              GestureDetector(
                onTap: onProfileClick,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.all(4),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: BpDrawables.appLogo(size: 34),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: onProfileClick,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hotelName.isNotEmpty ? hotelName : BpStrings.defaultHotelName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16.5,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        staffSubtitle,
                        style: const TextStyle(
                          color: Color(0xFFD1FAE5),
                          fontSize: 12.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: onScanQrClick,
                icon: const Icon(BpDrawables.icQrScan, size: 16, color: BpColors.brand),
                label: const Text(
                  BpStrings.scanQr,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: BpColors.brand,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: BpColors.brand,
                  elevation: 1,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  minimumSize: const Size(0, 38),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
