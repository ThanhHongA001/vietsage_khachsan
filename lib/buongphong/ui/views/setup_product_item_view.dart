import 'package:flutter/material.dart';

import '../../api/model/setup_item_model.dart';
import 'theme/bp_colors.dart';

class SetupProductItemView extends StatelessWidget {
  final SetupProductModel product;
  final ValueChanged<bool> onToggleActive;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const SetupProductItemView({
    super.key,
    required this.product,
    required this.onToggleActive,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Switch.adaptive(
            value: product.isActive,
            activeTrackColor: BpColors.brand,
            onChanged: onToggleActive,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: InkWell(
              onTap: onEdit,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: product.isActive ? BpColors.textDark : BpColors.textLight,
                        decoration: product.isActive ? null : TextDecoration.lineThrough,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Số lượng chuẩn: ${product.quantityLabel}',
                      style: const TextStyle(fontSize: 12.5, color: BpColors.textMuted),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Sửa',
            icon: const Icon(Icons.edit_outlined, size: 19, color: BpColors.brand),
            onPressed: onEdit,
          ),
          IconButton(
            tooltip: 'Xóa',
            icon: const Icon(Icons.delete_outline_rounded, size: 19, color: BpColors.danger),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
