import 'package:flutter/material.dart';

class HistoryDeleteConfirmDialogView extends StatelessWidget {
  const HistoryDeleteConfirmDialogView({
    super.key,
    required this.recordDisplayName,
    required this.onCancel,
    required this.onConfirm,
  });

  final String recordDisplayName;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Xóa bản ghi?'),
      content: Text(
        'Bạn có chắc muốn xóa "$recordDisplayName" không?',
      ),
      actions: [
        TextButton(
          onPressed: onCancel,
          child: const Text('Hủy'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          onPressed: onConfirm,
          child: const Text('Xóa'),
        ),
      ],
    );
  }
}
