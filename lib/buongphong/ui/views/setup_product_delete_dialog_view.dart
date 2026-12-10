import 'package:flutter/material.dart';

import 'theme/bp_colors.dart';

class SetupProductDeleteDialogView extends StatelessWidget {
  final String productName;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const SetupProductDeleteDialogView({
    super.key,
    required this.productName,
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Xóa sản phẩm'),
      content: Text('Bạn có chắc muốn xóa "$productName" khỏi danh sách kiểm tra setup?'),
      actions: [
        TextButton(
          onPressed: onCancel,
          child: const Text('Hủy'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: BpColors.danger,
            foregroundColor: Colors.white,
          ),
          onPressed: onConfirm,
          child: const Text('Xóa'),
        ),
      ],
    );
  }
}
