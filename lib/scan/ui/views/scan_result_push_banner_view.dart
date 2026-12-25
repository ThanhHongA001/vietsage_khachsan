import 'package:flutter/material.dart';

import '../../api/model/auth_session.dart';

class ScanResultPushBannerView extends StatelessWidget {
  const ScanResultPushBannerView({
    super.key,
    required this.accent,
    required this.isPushing,
    this.pushResult,
    required this.missingFieldLabels,
    required this.onPushToPc,
  });

  final Color accent;
  final bool isPushing;
  final MobilePushResult? pushResult;
  final List<String> missingFieldLabels;
  final VoidCallback onPushToPc;

  @override
  Widget build(BuildContext context) {
    if (isPushing) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: accent,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Đang gửi lên Box Check-in máy tính...',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final res = pushResult;
    if (res == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Icon(Icons.send_to_mobile_rounded, size: 20, color: accent),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Kiểm tra thông tin rồi gửi vào phòng đang mở trên web.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
            ),
            FilledButton.tonal(
              onPressed: onPushToPc,
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              child: const Text('Xác nhận gửi'),
            ),
          ],
        ),
      );
    }

    if (res.delivered) {
      final target = (res.targetLabel != null && res.targetLabel!.isNotEmpty)
          ? res.targetLabel!
          : 'Box Check-in';

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF86EFAC)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Icons.check_circle_rounded,
                size: 20,
                color: Color(0xFF15803D),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Đã điền vào $target',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF14532D),
                    ),
                  ),
                  if (missingFieldLabels.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      'Trên PC đã viền đỏ ô cần bổ sung: ${missingFieldLabels.join(', ')}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.amber.shade900,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            TextButton(
              onPressed: onPushToPc,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: const Color(0xFF15803D),
              ),
              child: const Text('Gửi lại'),
            ),
          ],
        ),
      );
    }

    if (res.isNoActiveCheckInBox) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFCD34D)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.desktop_access_disabled_rounded,
              size: 20,
              color: Color(0xFFB45309),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Máy tính chưa mở hộp Check-in',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF92400E),
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Mở phòng trên PC rồi bấm Gửi lại để tự điền ngay.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFFB45309),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: onPushToPc,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFD97706),
                visualDensity: VisualDensity.compact,
              ),
              child: const Text('Gửi lại'),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(
            Icons.warning_amber_rounded,
            size: 20,
            color: Colors.red.shade700,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              res.errorMessage ?? 'Chưa gửi được lên máy tính.',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Colors.red.shade800,
              ),
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            onPressed: onPushToPc,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              foregroundColor: Colors.red.shade700,
            ),
            child: const Text('Thử gửi lại'),
          ),
        ],
      ),
    );
  }
}
