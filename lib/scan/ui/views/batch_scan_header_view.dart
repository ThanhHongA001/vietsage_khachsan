import 'package:flutter/material.dart';

import '../../api/model/batch_scan_item.dart';

class BatchScanHeaderView extends StatelessWidget {
  const BatchScanHeaderView({
    super.key,
    required this.totalImages,
    required this.totalItems,
    required this.successCount,
    required this.duplicateCount,
    required this.failedCount,
    required this.selectedFilter,
    required this.skipDuplicates,
    required this.onSelectFilter,
    required this.onToggleSkipDuplicates,
  });

  final int totalImages;
  final int totalItems;
  final int successCount;
  final int duplicateCount;
  final int failedCount;
  final BatchResultFilter selectedFilter;
  final bool skipDuplicates;
  final ValueChanged<BatchResultFilter> onSelectFilter;
  final ValueChanged<bool> onToggleSkipDuplicates;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Column(
        children: [
          Row(
            children: [
              _StatBox(
                label: 'Ảnh đã quét',
                value: '$totalImages',
                color: const Color(0xFF334155),
              ),
              const SizedBox(width: 8),
              _StatBox(
                label: 'Đọc được',
                value: '$successCount',
                color: const Color(0xFF0F766E),
              ),
              const SizedBox(width: 8),
              _StatBox(
                label: 'Trùng mã',
                value: '$duplicateCount',
                color: const Color(0xFFD97706),
              ),
              const SizedBox(width: 8),
              _StatBox(
                label: 'Không đọc được',
                value: '$failedCount',
                color: const Color(0xFFDC2626),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _resultFilterChip(
                        'Tất cả ($totalItems)',
                        BatchResultFilter.all,
                      ),
                      const SizedBox(width: 6),
                      _resultFilterChip(
                        'Thành công ($successCount)',
                        BatchResultFilter.success,
                      ),
                      if (duplicateCount > 0) ...[
                        const SizedBox(width: 6),
                        _resultFilterChip(
                          'Trùng ($duplicateCount)',
                          BatchResultFilter.duplicate,
                        ),
                      ],
                      if (failedCount > 0) ...[
                        const SizedBox(width: 6),
                        _resultFilterChip(
                          'Lỗi ($failedCount)',
                          BatchResultFilter.failed,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (duplicateCount > 0) ...[
            const SizedBox(height: 4),
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => onToggleSkipDuplicates(!skipDuplicates),
              child: Row(
                children: [
                  SizedBox(
                    height: 30,
                    width: 30,
                    child: Checkbox(
                      value: skipDuplicates,
                      onChanged: (v) => onToggleSkipDuplicates(v ?? true),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Tự động bỏ qua mã trùng khi lưu lịch sử & xuất file',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.blueGrey.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _resultFilterChip(String label, BatchResultFilter value) {
    final selected = selectedFilter == value;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12.5)),
      selected: selected,
      visualDensity: VisualDensity.compact,
      onSelected: (_) => onSelectFilter(value),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: Colors.blueGrey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
