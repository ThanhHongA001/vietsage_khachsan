import 'package:flutter/material.dart';

import '../../api/model/room_model.dart';
import 'theme/bp_colors.dart';
import 'theme/bp_drawables.dart';

class TaskDetailInfoCardView extends StatelessWidget {
  final RoomModel room;

  const TaskDetailInfoCardView({
    super.key,
    required this.room,
  });

  @override
  Widget build(BuildContext context) {
    final isUrgent = room.priority?.toUpperCase() == 'URGENT';

    return Container(
      width: double.infinity,
      decoration: BpDrawables.bgCard,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Tầng: ', style: TextStyle(fontSize: 14.5, color: BpColors.textMuted)),
              Text(
                room.floor.isNotEmpty ? room.floor : '--',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: BpColors.textDark),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Loại phòng:', style: TextStyle(fontSize: 14, color: BpColors.textMuted)),
              const SizedBox(height: 4),
              Text(
                room.roomType,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: BpColors.textDark),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Text('Ưu tiên: ', style: TextStyle(fontSize: 14.5, color: BpColors.textMuted)),
              Text(
                isUrgent ? 'Khẩn cấp' : 'Bình thường',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: isUrgent ? BpColors.urgent : BpColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Người phụ trách:', style: TextStyle(fontSize: 14, color: BpColors.textMuted)),
              const SizedBox(height: 4),
              Text(
                (room.assignedToName != null && room.assignedToName!.isNotEmpty)
                    ? room.assignedToName!
                    : 'Chưa phân công',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: BpColors.textDark),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Cập nhật lúc:', style: TextStyle(fontSize: 14, color: BpColors.textMuted)),
              const SizedBox(height: 4),
              Text(
                room.updatedAt.isNotEmpty
                    ? room.updatedAt.replaceAll('T', ' ').replaceAll('Z', '')
                    : 'Vừa xong',
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: BpColors.textDark),
              ),
            ],
          ),
          if (room.description != null && room.description!.isNotEmpty) ...[
            const SizedBox(height: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Ghi chú:', style: TextStyle(fontSize: 14, color: BpColors.textMuted)),
                const SizedBox(height: 4),
                Text(
                  room.description!,
                  style: const TextStyle(fontSize: 14.5, color: BpColors.textDark),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
