import 'package:flutter/material.dart';

import 'theme/bp_colors.dart';
import 'theme/bp_drawables.dart';

class SetupChecklistEmptyView extends StatelessWidget {
  final VoidCallback onManageProductsClick;

  const SetupChecklistEmptyView({
    super.key,
    required this.onManageProductsClick,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BpDrawables.bgCard,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.inventory_2_outlined, size: 42, color: BpColors.textLight),
          const SizedBox(height: 10),
          const Text(
            'Chưa có sản phẩm nào trong danh sách kiểm tra',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: BpColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Bạn có thể bấm nút tùy chỉnh ở góc trên phải để thêm sản phẩm setup phòng.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: BpColors.textMuted),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onManageProductsClick,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Thêm sản phẩm kiểm tra'),
          ),
        ],
      ),
    );
  }
}
