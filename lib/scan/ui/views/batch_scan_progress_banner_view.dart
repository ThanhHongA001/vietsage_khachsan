import 'package:flutter/material.dart';

class BatchScanProgressBannerView extends StatelessWidget {
  const BatchScanProgressBannerView({
    super.key,
    required this.processedCount,
    required this.totalCount,
    required this.onCancel,
  });

  final int processedCount;
  final int totalCount;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final progress = totalCount > 0
        ? (processedCount / totalCount).clamp(0.0, 1.0)
        : null;

    return Container(
      color: const Color(0xFFF0FDFA),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Color(0xFF0F766E),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Đang quét ảnh $processedCount / $totalCount...',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F766E),
                  ),
                ),
              ),
              TextButton(
                onPressed: onCancel,
                style: TextButton.styleFrom(
                  foregroundColor: Colors.red.shade600,
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('Dừng'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: const Color(0xFFCCFBF1),
              color: const Color(0xFF0F766E),
            ),
          ),
        ],
      ),
    );
  }
}
