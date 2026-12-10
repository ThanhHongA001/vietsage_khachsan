import 'package:flutter/material.dart';

class LogoutConfirmDialogView extends StatelessWidget {
  const LogoutConfirmDialogView({
    super.key,
    required this.onCancel,
    required this.onConfirm,
  });

  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Đăng xuất khỏi ứng dụng?'),
      content: const Text(
        'Phiên đăng nhập trên điện thoại sẽ được thu hồi. Trình duyệt trên máy tính không bị ảnh hưởng.',
      ),
      actions: [
        TextButton(
          onPressed: onCancel,
          child: const Text('Hủy'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          onPressed: onConfirm,
          child: const Text('Đăng xuất'),
        ),
      ],
    );
  }
}
