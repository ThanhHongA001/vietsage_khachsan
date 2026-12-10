import 'package:flutter/material.dart';

import 'theme/bp_colors.dart';
import 'theme/bp_drawables.dart';

class SetupChecklistNoteCardView extends StatelessWidget {
  final TextEditingController noteController;

  const SetupChecklistNoteCardView({
    super.key,
    required this.noteController,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BpDrawables.bgCard,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.note_alt_outlined, size: 18, color: BpColors.brand),
              SizedBox(width: 6),
              Text(
                'Ghi chú setup phòng (không bắt buộc)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: BpColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: noteController,
            maxLines: 2,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              hintText: 'VD: Đã bổ sung thêm 1 gối theo yêu cầu khách...',
            ),
          ),
        ],
      ),
    );
  }
}
