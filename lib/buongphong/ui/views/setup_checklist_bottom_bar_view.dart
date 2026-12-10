import 'package:flutter/material.dart';

import 'theme/bp_colors.dart';

class SetupChecklistBottomBarView extends StatelessWidget {
  final bool allReviewed;
  final int missingCount;
  final int remainingCount;
  final bool isSubmitting;
  final VoidCallback onConfirmClick;

  const SetupChecklistBottomBarView({
    super.key,
    required this.allReviewed,
    required this.missingCount,
    required this.remainingCount,
    required this.isSubmitting,
    required this.onConfirmClick,
  });

  @override
  Widget build(BuildContext context) {
    final Color btnColor;
    final String btnLabel;
    if (!allReviewed) {
      btnColor = const Color(0xFF475569);
      btnLabel = 'Còn $remainingCount sản phẩm chưa kiểm tra';
    } else if (missingCount > 0) {
      btnColor = BpColors.amber;
      btnLabel = 'Xác nhận hoàn tất (thiếu $missingCount món)';
    } else {
      btnColor = BpColors.success;
      btnLabel = '✅  Xác nhận Setup OK & Hoàn tất phòng';
    }

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: BpColors.border)),
        boxShadow: [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 10,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: isSubmitting ? null : onConfirmClick,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: btnColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: isSubmitting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          btnLabel,
                          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
