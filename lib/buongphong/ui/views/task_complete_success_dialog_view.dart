import 'package:flutter/material.dart';

import 'theme/bp_colors.dart';
import 'theme/bp_strings.dart';

class TaskCompleteSuccessDialogView extends StatelessWidget {
  final String roomNumber;
  final String summaryLine;
  final String? title;
  final VoidCallback onClose;

  const TaskCompleteSuccessDialogView({
    super.key,
    required this.roomNumber,
    this.summaryLine = '',
    this.title,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedTitle = title ??
        (summaryLine.trim().isNotEmpty
            ? BpStrings.cleanDoneTitle
            : BpStrings.cleanDoneTitleSimple);
    final body = summaryLine.trim().isNotEmpty
        ? 'Phòng $roomNumber đã dọn xong và sẵn sàng đón khách!\n\n$summaryLine'
        : 'Phòng $roomNumber đã dọn xong và sẵn sàng đón khách!';

    return AlertDialog(
      title: Text(resolvedTitle),
      content: Text(
        body,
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
