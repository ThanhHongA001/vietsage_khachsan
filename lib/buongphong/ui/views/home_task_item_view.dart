import 'package:flutter/material.dart';

import '../../api/model/room_model.dart';
import 'theme/bp_colors.dart';
import 'theme/bp_drawables.dart';
import 'theme/bp_strings.dart';

class HomeTaskItemView extends StatelessWidget {
  final RoomModel room;
  final VoidCallback onTap;

  const HomeTaskItemView({
    super.key,
    required this.room,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final labelStatus = BpStrings.label(room.status);

    Color statusColor = BpColors.danger;
    Color statusBg = BpColors.urgentLight;
    if (labelStatus == 'Đang dọn') {
      statusColor = BpColors.amber;
      statusBg = BpColors.amberLight;
    } else if (labelStatus == 'Đã dọn') {
      statusColor = BpColors.success;
      statusBg = BpColors.successLight;
    }

    final isCleaningStarted = labelStatus == 'Đang dọn';
    final staffName = (isCleaningStarted && room.assignedToName != null && room.assignedToName!.isNotEmpty)
        ? room.assignedToName!
        : '';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BpDrawables.bgCard,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'Phòng ${room.roomNumber}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: BpColors.textDark,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    labelStatus,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Tầng ${room.floor.isNotEmpty ? room.floor : "--"}  •  Loại phòng: ${room.roomType}',
              style: const TextStyle(fontSize: 13.5, color: BpColors.textMuted),
            ),
            const SizedBox(height: 5),
            Text(
              'Người phụ trách: $staffName',
              style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: BpColors.border),
            const SizedBox(height: 10),
            const Row(
              children: [
                Text(
                  BpStrings.viewDetail,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: BpColors.brand,
                  ),
                ),
                SizedBox(width: 4),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 11,
                  color: BpColors.brand,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
