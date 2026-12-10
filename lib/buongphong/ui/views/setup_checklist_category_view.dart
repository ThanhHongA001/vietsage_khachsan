import 'package:flutter/material.dart';

import '../../api/model/setup_item_model.dart';
import 'setup_checklist_item_view.dart';
import 'theme/bp_colors.dart';
import 'theme/bp_drawables.dart';

class SetupChecklistCategoryView extends StatelessWidget {
  final String category;
  final List<SetupProductModel> items;
  final Map<String, SetupItemCheckState> checks;
  final void Function(SetupProductModel product) onToggleProductOk;
  final void Function(SetupProductModel product) onReportMissingClick;

  const SetupChecklistCategoryView({
    super.key,
    required this.category,
    required this.items,
    required this.checks,
    required this.onToggleProductOk,
    required this.onReportMissingClick,
  });

  @override
  Widget build(BuildContext context) {
    int doneInCat = 0;
    for (final item in items) {
      if (checks[item.id]?.isReviewed ?? false) {
        doneInCat++;
      }
    }

    return Container(
      width: double.infinity,
      decoration: BpDrawables.bgCard,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: const Color(0xFFF8FAFC),
            child: Row(
              children: [
                Icon(_categoryIcon(category), size: 17, color: BpColors.brand),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    category,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: BpColors.textDark,
                    ),
                  ),
                ),
                Text(
                  '$doneInCat/${items.length}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: doneInCat == items.length ? BpColors.success : BpColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: BpColors.border),
          for (int i = 0; i < items.length; i++) ...[
            SetupChecklistItemView(
              product: items[i],
              checkState: checks[items[i].id] ?? SetupItemCheckState(productId: items[i].id),
              onToggleOk: () => onToggleProductOk(items[i]),
              onReportMissing: () => onReportMissingClick(items[i]),
            ),
            if (i < items.length - 1)
              const Divider(height: 1, indent: 14, endIndent: 14, color: Color(0xFFF1F5F9)),
          ],
        ],
      ),
    );
  }

  IconData _categoryIcon(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('khăn') || lower.contains('vải')) {
      return Icons.dry_cleaning_outlined;
    }
    if (lower.contains('tắm') || lower.contains('cá nhân')) {
      return Icons.bathtub_outlined;
    }
    if (lower.contains('uống') || lower.contains('minibar')) {
      return Icons.local_cafe_outlined;
    }
    return Icons.bed_outlined;
  }
}
