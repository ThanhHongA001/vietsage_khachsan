import 'package:flutter/material.dart';

class SetupProductResetDialogView extends StatelessWidget {
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const SetupProductResetDialogView({
    super.key,
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Khôi phục danh sách mặc định'),
      content: const Text(
        'Toàn bộ thay đổi tùy chỉnh sẽ được đặt lại về danh sách sản phẩm setup mặc định của khách sạn. Tiếp tục?',
      ),
      actions: [
        TextButton(
          onPressed: onCancel,
          child: const Text('Hủy'),
        ),
        ElevatedButton(
          onPressed: onConfirm,
          child: const Text('Khôi phục'),
        ),
      ],
    );
  }
}
