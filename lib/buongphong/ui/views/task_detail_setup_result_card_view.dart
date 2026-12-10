import 'package:flutter/material.dart';

import '../../api/model/setup_item_model.dart';
import 'theme/bp_colors.dart';

class TaskDetailSetupResultCardView extends StatelessWidget {
  final RoomSetupRecord record;

  const TaskDetailSetupResultCardView({
    super.key,
    required this.record,
  });

  @override
  Widget build(BuildContext context) {
    final isOk = record.isFullyOk;
    final accentColor = isOk ? BpColors.success : BpColors.amber;
    final bgColor = isOk ? const Color(0xFFF0FDF4) : const Color(0xFFFFFBEB);
    final borderColor = isOk ? const Color(0xFFBBF7D0) : const Color(0xFFFDE68A);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isOk ? Icons.verified_rounded : Icons.warning_amber_rounded,
                color: accentColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isOk
                      ? 'Kiểm tra Setup OK (${record.okCount}/${record.totalItems} sản phẩm)'
                      : 'Setup hoàn tất • Thiếu ${record.missingCount}/${record.totalItems} sản phẩm',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: accentColor,
                  ),
                ),
              ),
            ],
          ),
          if (record.missingItems.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'Sản phẩm báo thiếu:',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF92400E)),
            ),
            const SizedBox(height: 4),
            for (final item in record.missingItems)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '• $item',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF92400E)),
                ),
              ),
          ],
          if (record.note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Ghi chú setup: ${record.note}',
              style: const TextStyle(fontSize: 13, color: BpColors.textDark),
            ),
          ],
          if (record.checkedBy.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Người kiểm tra: ${record.checkedBy}',
              style: const TextStyle(fontSize: 12, color: BpColors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}
