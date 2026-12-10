import 'package:flutter/material.dart';

import 'theme/bp_colors.dart';
import 'theme/bp_drawables.dart';

class SetupChecklistSummaryView extends StatelessWidget {
  final int total;
  final int reviewedCount;
  final int okCount;
  final int missingCount;
  final int remainingCount;
  final double progress;
  final bool allReviewed;
  final VoidCallback onMarkAllOkClick;
  final VoidCallback onClearAllClick;

  const SetupChecklistSummaryView({
    super.key,
    required this.total,
    required this.reviewedCount,
    required this.okCount,
    required this.missingCount,
    required this.remainingCount,
    required this.progress,
    required this.allReviewed,
    required this.onMarkAllOkClick,
    required this.onClearAllClick,
  });

  @override
  Widget build(BuildContext context) {
    final barColor = allReviewed
        ? (missingCount == 0 ? BpColors.success : BpColors.amber)
        : BpColors.brand;

    return Container(
      width: double.infinity,
      decoration: BpDrawables.bgCard,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: allReviewed
                      ? (missingCount == 0 ? BpColors.successLight : BpColors.amberLight)
                      : BpColors.brandLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  allReviewed ? Icons.fact_check_rounded : Icons.checklist_rtl_rounded,
                  color: barColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      allReviewed
                          ? (missingCount == 0
                              ? 'Đã kiểm tra đủ tất cả sản phẩm!'
                              : 'Đã kiểm tra xong (có $missingCount món thiếu)')
                          : 'Đã kiểm tra $reviewedCount / $total sản phẩm',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
                        color: BpColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Chạm vào từng mục để xác nhận đã bỏ vào phòng',
                      style: TextStyle(fontSize: 12.5, color: BpColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildMiniBadge('Đủ: $okCount', BpColors.success, BpColors.successLight),
              const SizedBox(width: 8),
              if (missingCount > 0) ...[
                _buildMiniBadge('Thiếu: $missingCount', BpColors.warning, BpColors.amberLight),
                const SizedBox(width: 8),
              ],
              _buildMiniBadge(
                'Còn lại: $remainingCount',
                BpColors.textMuted,
                const Color(0xFFF1F5F9),
              ),
              const Spacer(),
              if (okCount < total && total > 0)
                InkWell(
                  onTap: onMarkAllOkClick,
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Text(
                      'Đủ tất cả',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: BpColors.brand,
                      ),
                    ),
                  ),
                )
              else if (reviewedCount > 0)
                InkWell(
                  onTap: onClearAllClick,
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Text(
                      'Bỏ chọn',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: BpColors.textMuted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniBadge(String label, Color textColor, Color bgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }
}
