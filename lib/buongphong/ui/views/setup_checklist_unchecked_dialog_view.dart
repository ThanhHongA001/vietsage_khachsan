import 'package:flutter/material.dart';

class SetupChecklistUncheckedDialogView extends StatelessWidget {
  final String roomNumber;
  final int uncheckedCount;
  final String previewText;
  final VoidCallback onContinue;

  const SetupChecklistUncheckedDialogView({
    super.key,
    required this.roomNumber,
    required this.uncheckedCount,
    required this.previewText,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Chưa kiểm tra đủ sản phẩm',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      content: Text(
        'Còn $uncheckedCount sản phẩm chưa kiểm tra setup trong phòng $roomNumber:\n\n$previewText\n\nVui lòng kiểm tra đủ (hoặc bấm "Thiếu" nếu hết hàng) trước khi hoàn tất phòng.',
        style: const TextStyle(fontSize: 14, height: 1.45),
      ),
      actions: [
        ElevatedButton(
          onPressed: onContinue,
          child: const Text('Tiếp tục kiểm tra'),
        ),
      ],
    );
  }
}
