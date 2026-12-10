import 'dart:io';

import 'package:flutter/material.dart';

import '../../api/model/batch_scan_item.dart';
import '../../api/model/scan_record.dart';

class BatchScanItemView extends StatelessWidget {
  const BatchScanItemView({
    super.key,
    required this.item,
    required this.onTap,
    required this.onCopy,
    required this.onRemove,
  });

  final BatchScanItem item;
  final VoidCallback? onTap;
  final VoidCallback? onCopy;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final isSuccess =
        item.status == BatchItemStatus.success && item.record != null;
    final r = item.record;

    Color accent = const Color(0xFFDC2626);
    if (isSuccess && r != null) {
      accent = r.documentType == DocumentType.passport
          ? const Color(0xFF0369A1)
          : (r.documentType == DocumentType.barcode
              ? const Color(0xFF7C3AED)
              : const Color(0xFF0F766E));
    }

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: item.isDuplicate
              ? Colors.amber.shade300
              : (isSuccess ? Colors.grey.shade200 : Colors.red.shade100),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Source image thumbnail
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: Image.file(
                    File(item.imagePath),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: const Color(0xFFF1F5F9),
                      child: Icon(
                        Icons.image_outlined,
                        color: Colors.blueGrey.shade400,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Decoded info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _SmallTag(
                          text: isSuccess
                              ? r!.documentType.label
                              : 'Không đọc được',
                          color: accent,
                        ),
                        if (item.isDuplicate)
                          _SmallTag(
                            text: item.isDuplicateInHistoryToday
                                ? 'Trùng hôm nay'
                                : 'Trùng mã',
                            color: const Color(0xFFD97706),
                          ),
                        if (item.isSavedToHistory)
                          const _SmallTag(
                            text: 'Đã lưu',
                            color: Color(0xFF16A34A),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (isSuccess && r != null) ...[
                      Text(
                        r.fullName.isNotEmpty ? r.fullName : r.documentNumber,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        r.documentNumber,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: accent,
                        ),
                      ),
                      if (r.dateOfBirth.isNotEmpty ||
                          r.gender.isNotEmpty ||
                          (r.documentType != DocumentType.barcode &&
                              r.nationality.isNotEmpty)) ...[
                        const SizedBox(height: 2),
                        Text(
                          [
                            if (r.dateOfBirth.isNotEmpty) r.dateOfBirth,
                            if (r.gender.isNotEmpty) r.gender,
                            if (r.documentType != DocumentType.barcode &&
                                r.nationality.isNotEmpty)
                              r.nationality,
                          ].join(' • '),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                      if (r.note.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Ghi chú: ${r.note}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.amber.shade900,
                          ),
                        ),
                      ],
                    ] else ...[
                      Text(
                        item.errorMessage ?? 'Không đọc được ảnh này.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.red.shade700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      item.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
              // Quick item actions
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onCopy != null)
                    IconButton(
                      tooltip: 'Copy',
                      visualDensity: VisualDensity.compact,
                      onPressed: onCopy,
                      icon: Icon(
                        Icons.copy_rounded,
                        size: 18,
                        color: Colors.blueGrey.shade600,
                      ),
                    ),
                  IconButton(
                    tooltip: 'Bỏ khỏi danh sách',
                    visualDensity: VisualDensity.compact,
                    onPressed: onRemove,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmallTag extends StatelessWidget {
  const _SmallTag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
