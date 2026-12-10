import 'package:flutter/material.dart';

import '../../api/model/auth_session.dart';

class BatchScanPushBannerView extends StatelessWidget {
  const BatchScanPushBannerView({
    super.key,
    required this.isPushing,
    required this.pushableCount,
    required this.lastPushedGuestCount,
    this.lastPushResult,
    required this.missingFieldLabels,
    required this.onPushToPc,
  });

  final bool isPushing;
  final int pushableCount;
  final int lastPushedGuestCount;
  final MobilePushResult? lastPushResult;
  final List<String> missingFieldLabels;
  final VoidCallback onPushToPc;

  @override
  Widget build(BuildContext context) {
    const brandTeal = Color(0xFF0F766E);
    final count = pushableCount > 0 ? pushableCount : lastPushedGuestCount;

    Widget card;
    if (isPushing) {
      card = Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: brandTeal,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Đang tự đẩy $lastPushedGuestCount khách lên Box Check-in PC...',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      final res = lastPushResult;
      if (res == null) {
        card = Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.send_to_mobile_rounded,
                size: 20,
                color: brandTeal,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Đẩy $count khách lên Box Check-in PC',
                  style: const TextStyle(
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
                child: const Text('Đẩy lên PC'),
              ),
            ],
          ),
        );
      } else if (res.delivered) {
        final target = (res.targetLabel != null && res.targetLabel!.isNotEmpty)
            ? res.targetLabel!
            : 'Box Check-in PC';
        final pushedCount = res.guestCount > 0
            ? res.guestCount
            : (lastPushedGuestCount > 0 ? lastPushedGuestCount : count);
        card = Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                      'Đã đẩy $pushedCount khách vào $target',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF14532D),
                      ),
                    ),
                    if (missingFieldLabels.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Trên PC cần bổ sung: ${missingFieldLabels.join(', ')}',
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
              if (pushableCount > 0)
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
      } else if (res.isNoActiveCheckInBox) {
        card = Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Máy tính chưa mở hộp Check-in',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF92400E),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Mở phòng trên PC rồi bấm Gửi lại ($count khách).',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),
              ),
              if (pushableCount > 0) ...[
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
            ],
          ),
        );
      } else {
        card = Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                  res.errorMessage ?? 'Chưa đẩy được dữ liệu lên máy tính.',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.red.shade800,
                  ),
                ),
              ),
              if (pushableCount > 0) ...[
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
            ],
          ),
        );
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: card,
    );
  }
}
