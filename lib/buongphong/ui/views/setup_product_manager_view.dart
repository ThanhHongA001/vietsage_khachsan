import 'package:flutter/material.dart';

import '../../api/model/setup_item_model.dart';
import 'setup_product_category_view.dart';
import 'theme/bp_colors.dart';
import 'theme/bp_drawables.dart';

class SetupProductManagerView extends StatelessWidget {
  final List<SetupProductModel> products;
  final VoidCallback onBackClick;
  final VoidCallback onAddProductClick;
  final VoidCallback onResetDefaultClick;
  final void Function(SetupProductModel product, bool isActive) onToggleActive;
  final void Function(SetupProductModel product) onEditProduct;
  final void Function(SetupProductModel product) onDeleteProduct;

  const SetupProductManagerView({
    super.key,
    required this.products,
    required this.onBackClick,
    required this.onAddProductClick,
    required this.onResetDefaultClick,
    required this.onToggleActive,
    required this.onEditProduct,
    required this.onDeleteProduct,
  });

  @override
  Widget build(BuildContext context) {
    final activeCount = products.where((p) => p.isActive).length;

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
        title: const Text(
          'Danh Sách Sản Phẩm Setup',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        actions: [
          IconButton(
            tooltip: 'Khôi phục danh sách mặc định',
            icon: const Icon(Icons.restore_rounded, color: Colors.white),
            onPressed: onResetDefaultClick,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: onAddProductClick,
        backgroundColor: BpColors.brand,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Thêm sản phẩm',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  decoration: BpDrawables.bgCard,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: BpColors.brandLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.inventory_2_outlined,
                          color: BpColors.brand,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Đang áp dụng $activeCount / ${products.length} sản phẩm',
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                                color: BpColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Các sản phẩm đang bật sẽ hiển thị trong danh sách kiểm tra setup sau khi dọn phòng xong.',
                              style: TextStyle(fontSize: 12.5, color: BpColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (products.isEmpty)
                  Container(
                    width: double.infinity,
                    decoration: BpDrawables.bgCard,
                    padding: const EdgeInsets.all(24),
                    child: const Center(
                      child: Text(
                        'Chưa có sản phẩm nào. Bấm "Thêm sản phẩm" để tạo mới.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: BpColors.textMuted, fontSize: 14),
                      ),
                    ),
                  )
                else
                  for (final entry in grouped.entries) ...[
                    SetupProductCategoryView(
                      category: entry.key,
                      items: entry.value,
                      onToggleActive: onToggleActive,
                      onEditProduct: onEditProduct,
                      onDeleteProduct: onDeleteProduct,
                    ),
                    const SizedBox(height: 14),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
