import 'package:flutter/material.dart';

import '../../api/model/room_model.dart';
import '../../api/model/setup_item_model.dart';
import 'setup_checklist_bottom_bar_view.dart';
import 'setup_checklist_category_view.dart';
import 'setup_checklist_empty_view.dart';
import 'setup_checklist_note_card_view.dart';
import 'setup_checklist_summary_view.dart';
import 'theme/bp_colors.dart';
import 'theme/bp_drawables.dart';

class SetupChecklistView extends StatelessWidget {
  final RoomModel room;
  final List<SetupProductModel> products;
  final Map<String, SetupItemCheckState> checks;
  final TextEditingController noteController;
  final bool isSubmitting;
  final VoidCallback onBackClick;
  final VoidCallback onManageProductsClick;
  final VoidCallback onMarkAllOkClick;
  final VoidCallback onClearAllClick;
  final void Function(SetupProductModel product) onToggleProductOk;
  final void Function(SetupProductModel product) onReportMissingClick;
  final VoidCallback onConfirmClick;

  const SetupChecklistView({
    super.key,
    required this.room,
    required this.products,
    required this.checks,
    required this.noteController,
    required this.isSubmitting,
    required this.onBackClick,
    required this.onManageProductsClick,
    required this.onMarkAllOkClick,
    required this.onClearAllClick,
    required this.onToggleProductOk,
    required this.onReportMissingClick,
    required this.onConfirmClick,
  });

  @override
  Widget build(BuildContext context) {
    final total = products.length;
    int okCount = 0;
    int missingCount = 0;

    for (final p in products) {
      final status = checks[p.id]?.status ?? SetupItemStatus.unchecked;
      if (status == SetupItemStatus.ok) {
        okCount++;
      } else if (status == SetupItemStatus.missing) {
        missingCount++;
      }
    }

    final reviewedCount = okCount + missingCount;
    final remainingCount = total - reviewedCount;
    final progress = total > 0 ? reviewedCount / total : 1.0;
    final allReviewed = remainingCount == 0;

    final grouped = <String, List<SetupProductModel>>{};
    for (final p in products) {
      grouped.putIfAbsent(p.category, () => []).add(p);
    }

    return Scaffold(
      backgroundColor: BpColors.background,
      appBar: AppBar(
        backgroundColor: BpColors.brand,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(BpDrawables.icArrowBack, color: Colors.white, size: 20),
          onPressed: onBackClick,
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kiểm tra Setup • Phòng ${room.roomNumber}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16.5),
            ),
            const Text(
              'Xác nhận đồ đã bỏ vào phòng trước khi hoàn tất',
              style: TextStyle(fontSize: 11.5, color: Color(0xFFD1FAE5)),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Tùy chỉnh danh sách sản phẩm',
            icon: const Icon(Icons.tune_rounded, color: Colors.white),
            onPressed: onManageProductsClick,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SetupChecklistSummaryView(
                        total: total,
                        reviewedCount: reviewedCount,
                        okCount: okCount,
                        missingCount: missingCount,
                        remainingCount: remainingCount,
                        progress: progress,
                        allReviewed: allReviewed,
                        onMarkAllOkClick: onMarkAllOkClick,
                        onClearAllClick: onClearAllClick,
                      ),
                      const SizedBox(height: 16),
                      if (products.isEmpty)
                        SetupChecklistEmptyView(
                          onManageProductsClick: onManageProductsClick,
                        )
                      else ...[
                        for (final entry in grouped.entries) ...[
                          SetupChecklistCategoryView(
                            category: entry.key,
                            items: entry.value,
                            checks: checks,
                            onToggleProductOk: onToggleProductOk,
                            onReportMissingClick: onReportMissingClick,
                          ),
                          const SizedBox(height: 14),
                        ],
                      ],
                      SetupChecklistNoteCardView(noteController: noteController),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SetupChecklistBottomBarView(
            allReviewed: allReviewed,
            missingCount: missingCount,
            remainingCount: remainingCount,
            isSubmitting: isSubmitting,
            onConfirmClick: onConfirmClick,
          ),
        ],
      ),
    );
  }
}
