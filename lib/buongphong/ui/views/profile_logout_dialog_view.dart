import 'package:flutter/material.dart';

import 'theme/bp_colors.dart';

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
      content: const Text('Bạn có chắc chắn muốn đăng xuất khỏi ứng dụng?'),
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
          child: const Text('Đăng xuất'),
        ),
      ],
    );
  }
}
