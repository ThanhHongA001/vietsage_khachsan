import 'package:flutter/material.dart';

import '../../api/model/scan_record.dart';

class RecentScanItemView extends StatelessWidget {
  const RecentScanItemView({
    super.key,
    required this.record,
    required this.formattedTime,
    required this.onTap,
    required this.onCopy,
    required this.onDelete,
  });

  final ScanRecord record;
  final String formattedTime;
  final VoidCallback onTap;
  final VoidCallback onCopy;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final r = record;
    final isFailed = r.isFailed;
    final isDuplicate = r.isDuplicateStatus;
    final isPassport = r.documentType == DocumentType.passport;
    final isBarcode = r.documentType == DocumentType.barcode;
    final accent = isFailed
        ? const Color(0xFFDC2626)
        : (isDuplicate
            ? const Color(0xFFD97706)
            : (isPassport
                ? const Color(0xFF0369A1)
                : (isBarcode
                    ? const Color(0xFF7C3AED)
                    : const Color(0xFF0F766E))));
    final icon = isFailed
        ? Icons.error_outline_rounded
        : (isPassport
            ? Icons.menu_book_rounded
            : (isBarcode ? Icons.qr_code_2_rounded : Icons.badge_rounded));
    final (Color statusFg, Color statusBg) = switch (r.scanStatus) {
      ScanStatus.success => (const Color(0xFF15803D), const Color(0xFFDCFCE7)),
      ScanStatus.duplicate => (const Color(0xFFB45309), const Color(0xFFFEF3C7)),
      ScanStatus.failed => (const Color(0xFFB91C1C), const Color(0xFFFEE2E2)),
    };

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isFailed
              ? Colors.red.shade200
              : (isDuplicate ? Colors.amber.shade300 : Colors.grey.shade200),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            r.scanStatus.label,
                            style: TextStyle(
                              color: statusFg,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isFailed
                                  ? r.scanSource.label
                                  : r.documentType.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: accent,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          formattedTime,
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      r.fullName.isNotEmpty
                          ? r.fullName
                          : (r.documentNumber.isNotEmpty
                              ? r.documentNumber
                              : 'Không đọc được giấy tờ'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15.5,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    if (!isFailed && r.documentNumber.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        r.documentNumber,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: accent,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                    if (r.statusMessage.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        r.statusMessage,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: isFailed
                              ? Colors.red.shade700
                              : Colors.amber.shade900,
                        ),
                      ),
                    ],
                    if (r.dateOfBirth.isNotEmpty ||
                        r.gender.isNotEmpty ||
                        (!isBarcode && r.nationality.isNotEmpty)) ...[
                      const SizedBox(height: 3),
                      Text(
                        [
                          if (r.dateOfBirth.isNotEmpty) r.dateOfBirth,
                          if (r.gender.isNotEmpty) r.gender,
                          if (!isBarcode && r.nationality.isNotEmpty)
                            r.nationality,
                        ].join(' • '),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                    if (r.note.isNotEmpty) ...[
                      const SizedBox(height: 3),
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
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Copy',
                    visualDensity: VisualDensity.compact,
                    onPressed: onCopy,
                    icon: const Icon(Icons.copy_rounded, size: 18),
                  ),
                  IconButton(
                    tooltip: 'Xóa',
                    visualDensity: VisualDensity.compact,
                    onPressed: onDelete,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: Colors.red.shade400,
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
