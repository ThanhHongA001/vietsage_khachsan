import 'package:flutter/material.dart';

import '../../api/model/auth_session.dart';

class AccountPcStatusCardView extends StatelessWidget {
  const AccountPcStatusCardView({
    super.key,
    required this.activeTargets,
    required this.isCheckingStatus,
    this.statusMessage,
    required this.onCheckStatus,
  });

  final List<ActiveCheckInTarget> activeTargets;
  final bool isCheckingStatus;
  final String? statusMessage;
  final VoidCallback onCheckStatus;

  @override
  Widget build(BuildContext context) {
    const brandTeal = Color(0xFF0F766E);

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: activeTargets.isNotEmpty
            ? const Color(0xFFF0FDFA)
            : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: activeTargets.isNotEmpty
              ? const Color(0xFF99F6E4)
              : Colors.grey.shade200,
        ),
      ),
      child: Row(
        children: [
          Icon(
            activeTargets.isNotEmpty
                ? Icons.desktop_windows_rounded
                : Icons.desktop_access_disabled_rounded,
            size: 20,
            color:
                activeTargets.isNotEmpty ? brandTeal : Colors.blueGrey.shade400,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: isCheckingStatus
                ? Text(
                    'Đang kiểm tra Box Check-in trên PC...',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.blueGrey.shade600,
                    ),
                  )
                : activeTargets.isNotEmpty
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'PC đang mở Box Check-in:',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: brandTeal,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            activeTargets
                                .map((t) => t.targetLabel)
                                .where((s) => s.isNotEmpty)
                                .join(', '),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      )
                    : Text(
                        statusMessage ??
                            'Máy tính hiện chưa mở hộp Check-in nào.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.blueGrey.shade600,
                        ),
                      ),
          ),
          TextButton(
            onPressed: isCheckingStatus ? null : onCheckStatus,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
            ),
            child: const Text('Kiểm tra'),
          ),
        ],
      ),
    );
  }
}
