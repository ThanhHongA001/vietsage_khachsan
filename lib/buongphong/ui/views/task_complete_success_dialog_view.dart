import 'package:flutter/material.dart';

import 'theme/bp_colors.dart';
import 'theme/bp_strings.dart';

class TaskCompleteSuccessDialogView extends StatelessWidget {
  final String roomNumber;
  final String summaryLine;
  final VoidCallback onClose;

  const TaskCompleteSuccessDialogView({
    super.key,
    required this.roomNumber,
    required this.summaryLine,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(BpStrings.cleanDoneTitle),
      content: Text(
        'Phòng $roomNumber đã dọn xong và sẵn sàng đón khách!\n\n$summaryLine',
        style: const TextStyle(fontSize: 14.5, height: 1.4),
      ),
      actions: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: BpColors.success,
            foregroundColor: Colors.white,
          ),
          onPressed: onClose,
          child: const Text(BpStrings.close),
        ),
      ],
    );
  }
}
