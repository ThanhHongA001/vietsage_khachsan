import 'package:flutter/material.dart';

import '../../api/model/setup_item_model.dart';
import 'theme/bp_colors.dart';

class SetupChecklistItemView extends StatelessWidget {
  final SetupProductModel product;
  final SetupItemCheckState checkState;
  final VoidCallback onToggleOk;
  final VoidCallback onReportMissing;

  const SetupChecklistItemView({
    super.key,
    required this.product,
    required this.checkState,
    required this.onToggleOk,
    required this.onReportMissing,
  });

  @override
  Widget build(BuildContext context) {
    final isOk = checkState.status == SetupItemStatus.ok;
    final isMissing = checkState.status == SetupItemStatus.missing;

    Color rowBg = Colors.white;
    if (isOk) {
      rowBg = const Color(0xFFF0FDF4);
    } else if (isMissing) {
      rowBg = const Color(0xFFFFFBEB);
    }

    return Material(
      color: rowBg,
      child: InkWell(
        onTap: onToggleOk,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: isOk
                      ? BpColors.success
                      : (isMissing ? BpColors.amber : Colors.white),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isOk
                        ? BpColors.success
                        : (isMissing ? BpColors.amber : const Color(0xFFCBD5E1)),
                    width: 2,
                  ),
                ),
                child: isOk
                    ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
                    : (isMissing
                        ? const Icon(Icons.priority_high_rounded, size: 17, color: Colors.white)
                        : null),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: isOk ? const Color(0xFF166534) : BpColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: isOk
                                ? BpColors.successLight
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'SL chuẩn: ${product.quantityLabel}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isOk ? const Color(0xFF15803D) : BpColors.textMuted,
                            ),
                          ),
                        ),
                        if (isOk) ...[
                          const SizedBox(width: 8),
                          const Text(
                            'Đã bỏ đủ',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: BpColors.success,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (isMissing) ...[
                      const SizedBox(height: 4),
                      Text(
                        checkState.note.isNotEmpty
                            ? 'Báo thiếu: ${checkState.note}'
                            : 'Đã báo thiếu / hết hàng',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: BpColors.warning,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: onReportMissing,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                  decoration: BoxDecoration(
                    color: isMissing ? BpColors.amberLight : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isMissing ? const Color(0xFFF59E0B) : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Text(
                    isMissing ? 'Sửa' : 'Thiếu',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isMissing ? BpColors.warning : BpColors.textMuted,
                    ),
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
