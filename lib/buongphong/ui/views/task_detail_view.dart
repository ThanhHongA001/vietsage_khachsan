import 'package:flutter/material.dart';

import '../../api/model/room_model.dart';
import '../../api/model/setup_item_model.dart';
import 'task_detail_action_bar_view.dart';
import 'task_detail_header_view.dart';
import 'task_detail_info_card_view.dart';
import 'theme/bp_colors.dart';
import 'theme/bp_strings.dart';

class TaskDetailView extends StatelessWidget {
  final RoomModel room;
  final bool isBusy;
  final String? errorMessage;
  final bool showRoomSetup;
  final int setupCheckedCount;
  final int setupTotalCount;
  final RoomSetupRecord? setupRecord;
  final VoidCallback onBackClick;
  final VoidCallback onStartCleanClick;
  final VoidCallback onCompleteClick;
  final VoidCallback onRecleanClick;

  const TaskDetailView({
    super.key,
    required this.room,
    required this.isBusy,
    this.errorMessage,
    this.showRoomSetup = false,
    this.setupCheckedCount = 0,
    this.setupTotalCount = 0,
    this.setupRecord,
    required this.onBackClick,
    required this.onStartCleanClick,
    required this.onCompleteClick,
    required this.onRecleanClick,
  });

  @override
  Widget build(BuildContext context) {
    final labelStatus = BpStrings.label(room.status);

    Color statusColor = BpColors.urgent;
    if (labelStatus == 'Đang dọn') {
      statusColor = BpColors.amber;
    } else if (labelStatus == 'Đã dọn') {
      statusColor = BpColors.success;
    }

    final isNeedClean = labelStatus == 'Cần dọn';
    final isCleaning = labelStatus == 'Đang dọn';
    final isCleaned = labelStatus == 'Đã dọn';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TaskDetailHeaderView(
                    roomNumber: room.roomNumber,
                    labelStatus: labelStatus,
                    statusColor: statusColor,
                    onBackClick: onBackClick,
                  ),
                  const SizedBox(height: 20),
                  TaskDetailInfoCardView(room: room),
                  if (errorMessage != null && errorMessage!.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: BpColors.urgentLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFCA5A5)),
                      ),
                      child: Text(
                        errorMessage!,
                        style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13.5),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  TaskDetailActionBarView(
                    isNeedClean: isNeedClean,
                    isCleaning: isCleaning,
                    isCleaned: isCleaned,
                    isBusy: isBusy,
                    showRoomSetup: showRoomSetup,
                    setupCheckedCount: setupCheckedCount,
                    setupTotalCount: setupTotalCount,
                    setupRecord: setupRecord,
                    onStartCleanClick: onStartCleanClick,
                    onCompleteClick: onCompleteClick,
                    onRecleanClick: onRecleanClick,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
