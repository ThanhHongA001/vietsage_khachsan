import 'package:flutter/material.dart';

import 'theme/bp_colors.dart';

class TaskRecleanConfirmDialogView extends StatelessWidget {
  final String roomNumber;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const TaskRecleanConfirmDialogView({
    super.key,
    required this.roomNumber,
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Báo phòng cần dọn lại'),
      content: Text('Chuyển phòng $roomNumber về trạng thái "Cần dọn"?'),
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
          child: const Text('Đồng ý'),
        ),
      ],
    );
  }
}
