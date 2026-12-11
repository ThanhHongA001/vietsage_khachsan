import 'package:flutter/material.dart';

import '../../api/model/setup_item_model.dart';
import 'task_detail_setup_result_card_view.dart';
import 'theme/bp_colors.dart';
import 'theme/bp_strings.dart';

class TaskDetailActionBarView extends StatelessWidget {
  final bool isNeedClean;
  final bool isCleaning;
  final bool isCleaned;
  final bool isBusy;
  final bool showRoomSetup;
  final int setupCheckedCount;
  final int setupTotalCount;
  final RoomSetupRecord? setupRecord;
  final VoidCallback onStartCleanClick;
  final VoidCallback onCompleteClick;
  final VoidCallback onRecleanClick;

  const TaskDetailActionBarView({
    super.key,
    required this.isNeedClean,
    required this.isCleaning,
    required this.isCleaned,
    required this.isBusy,
    this.showRoomSetup = false,
    required this.setupCheckedCount,
    required this.setupTotalCount,
    this.setupRecord,
    required this.onStartCleanClick,
    required this.onCompleteClick,
    required this.onRecleanClick,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isNeedClean)
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: isBusy ? null : onStartCleanClick,
              style: ElevatedButton.styleFrom(
                backgroundColor: BpColors.brand,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: isBusy
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text(
                      BpStrings.startClean,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
        if (isCleaning) ...[
          if (showRoomSetup && setupTotalCount > 0)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: setupCheckedCount > 0
                    ? BpColors.brandLight.withValues(alpha: 0.65)
                    : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: setupCheckedCount > 0
                      ? BpColors.brand.withValues(alpha: 0.4)
                      : BpColors.border,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    setupCheckedCount > 0
                        ? Icons.checklist_rtl_rounded
                        : Icons.inventory_2_outlined,
                    size: 18,
                    color: BpColors.brand,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      setupCheckedCount > 0
                          ? 'Đang kiểm tra setup: $setupCheckedCount/$setupTotalCount sản phẩm'
                          : 'Sau khi dọn xong sẽ kiểm tra $setupTotalCount sản phẩm setup phòng',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: BpColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: isBusy ? null : onCompleteClick,
              style: ElevatedButton.styleFrom(
                backgroundColor: BpColors.success,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: isBusy
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(
                      showRoomSetup
                          ? '✅  ${BpStrings.completeClean}'
                          : '✅  ${BpStrings.completeCleanSimple}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
        ],
        if (isCleaned) ...[
          if (showRoomSetup && setupRecord != null) ...[
            TaskDetailSetupResultCardView(record: setupRecord!),
            const SizedBox(height: 16),
          ],
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton(
              onPressed: isBusy ? null : onRecleanClick,
              style: OutlinedButton.styleFrom(
                foregroundColor: BpColors.danger,
                side: const BorderSide(color: BpColors.danger, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: isBusy
                  ? const CircularProgressIndicator(color: BpColors.danger)
                  : const Text(
                      BpStrings.recleanBtn,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
        ],
      ],
    );
  }
}
