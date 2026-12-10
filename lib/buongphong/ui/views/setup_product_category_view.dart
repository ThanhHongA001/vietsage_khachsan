import 'package:flutter/material.dart';

import '../../api/model/setup_item_model.dart';
import 'setup_product_item_view.dart';
import 'theme/bp_colors.dart';
import 'theme/bp_drawables.dart';

class SetupProductCategoryView extends StatelessWidget {
  final String category;
  final List<SetupProductModel> items;
  final void Function(SetupProductModel product, bool isActive) onToggleActive;
  final void Function(SetupProductModel product) onEditProduct;
  final void Function(SetupProductModel product) onDeleteProduct;

  const SetupProductCategoryView({
    super.key,
    required this.category,
    required this.items,
    required this.onToggleActive,
    required this.onEditProduct,
    required this.onDeleteProduct,
  });

  @override
  Widget build(BuildContext context) {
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
                Text(
                  category,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: BpColors.textDark,
                  ),
                ),
                const Spacer(),
                Text(
                  '${items.length} mục',
                  style: const TextStyle(fontSize: 12.5, color: BpColors.textMuted),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: BpColors.border),
          for (int i = 0; i < items.length; i++) ...[
            SetupProductItemView(
              product: items[i],
              onToggleActive: (val) => onToggleActive(items[i], val),
              onEdit: () => onEditProduct(items[i]),
              onDelete: () => onDeleteProduct(items[i]),
            ),
            if (i < items.length - 1)
              const Divider(height: 1, indent: 14, endIndent: 14, color: Color(0xFFF1F5F9)),
          ],
        ],
      ),
    );
  }
}
