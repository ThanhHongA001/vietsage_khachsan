import 'package:flutter/material.dart';

import '../../api/model/setup_item_model.dart';
import 'theme/bp_colors.dart';

class SetupChecklistMissingDialogView extends StatelessWidget {
  final SetupProductModel product;
  final TextEditingController reasonController;
  final bool isCurrentlyMissing;
  final VoidCallback? onClearMissing;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const SetupChecklistMissingDialogView({
    super.key,
    required this.product,
    required this.reasonController,
    required this.isCurrentlyMissing,
    this.onClearMissing,
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Báo thiếu: ${product.name}',
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Số lượng chuẩn: ${product.quantityLabel}',
            style: const TextStyle(fontSize: 13.5, color: BpColors.textMuted),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: reasonController,
            autofocus: true,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Lý do / ghi chú thiếu',
              hintText: 'VD: Hết hàng trong kho, chỉ còn 1 cái...',
            ),
          ),
        ],
      ),
      actions: [
        if (isCurrentlyMissing && onClearMissing != null)
          TextButton(
            onPressed: onClearMissing,
            child: const Text('Bỏ báo thiếu'),
          ),
        TextButton(
          onPressed: onCancel,
          child: const Text('Hủy'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: BpColors.amber,
            foregroundColor: Colors.white,
          ),
          onPressed: onConfirm,
          child: const Text('Xác nhận thiếu'),
        ),
      ],
    );
  }
}
