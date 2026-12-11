import 'package:flutter/material.dart';

class ProfileLogoutDialogView extends StatelessWidget {
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const ProfileLogoutDialogView({
    super.key,
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Đăng xuất'),
      content: const Text('Xác nhận đăng xuất?'),
      actions: [
        TextButton(
          onPressed: onCancel,
          child: const Text('Thoát'),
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
