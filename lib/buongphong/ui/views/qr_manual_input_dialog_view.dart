import 'package:flutter/material.dart';

class QrManualInputDialogView extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onCancel;
  final VoidCallback onSubmit;

  const QrManualInputDialogView({
    super.key,
    required this.controller,
    required this.onCancel,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nhập mã hoặc số phòng'),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: const InputDecoration(
          hintText: 'Nhập số phòng (VD: 101) hoặc link QR',
        ),
      ),
      actions: [
        TextButton(
          onPressed: onCancel,
          child: const Text('Hủy'),
        ),
        ElevatedButton(
          onPressed: onSubmit,
          child: const Text('Xem phòng'),
        ),
      ],
    );
  }
}
