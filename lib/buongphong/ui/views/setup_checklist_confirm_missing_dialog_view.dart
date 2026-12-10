import 'package:flutter/material.dart';

import 'theme/bp_colors.dart';

class SetupChecklistConfirmMissingDialogView extends StatelessWidget {
  final String roomNumber;
  final List<String> missingLabels;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const SetupChecklistConfirmMissingDialogView({
    super.key,
    required this.roomNumber,
    required this.missingLabels,
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Xác nhận hoàn tất (có sản phẩm thiếu)?',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      content: Text(
        'Phòng $roomNumber có ${missingLabels.length} sản phẩm đang báo thiếu:\n\n'
        '${missingLabels.map((e) => '• $e').join('\n')}\n\n'
        'Bạn vẫn muốn xác nhận hoàn tất dọn phòng này?',
        style: const TextStyle(fontSize: 14, height: 1.45),
      ),
      actions: [
        TextButton(
          onPressed: onCancel,
          child: const Text('Kiểm tra lại'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: BpColors.amber,
            foregroundColor: Colors.white,
          ),
          onPressed: onConfirm,
          child: const Text('Vẫn hoàn tất'),
        ),
      ],
    );
  }
}
