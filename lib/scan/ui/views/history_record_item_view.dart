import 'package:flutter/material.dart';

import '../../api/model/scan_record.dart';

class HistoryRecordItemView extends StatelessWidget {
  const HistoryRecordItemView({
    super.key,
    required this.record,
    required this.formattedTimestamp,
    required this.onTap,
    required this.onCopy,
    required this.onDelete,
  });

  final ScanRecord record;
  final String formattedTimestamp;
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
    final borderColor = isFailed
        ? Colors.red.shade200
        : (isDuplicate ? Colors.amber.shade300 : Colors.grey.shade200);

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _buildStatusBadge(r.scanStatus),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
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
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formattedTimestamp,
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                r.fullName.isNotEmpty
                    ? r.fullName
                    : (r.documentNumber.isNotEmpty
                        ? r.documentNumber
                        : 'Không đọc được giấy tờ'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              if (!isFailed && r.documentNumber.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.numbers_rounded,
                      size: 15,
                      color: Colors.blueGrey.shade500,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        r.documentNumber,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (!isFailed &&
                  (r.dateOfBirth.isNotEmpty ||
                      r.gender.isNotEmpty ||
                      (!isBarcode && r.nationality.isNotEmpty))) ...[
                const SizedBox(height: 4),
                Text(
                  [
                    if (r.dateOfBirth.isNotEmpty) r.dateOfBirth,
                    if (r.gender.isNotEmpty) r.gender,
                    if (!isBarcode && r.nationality.isNotEmpty) r.nationality,
                  ].join(' • '),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
              if (r.statusMessage.isNotEmpty) ...[
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                  decoration: BoxDecoration(
                    color: isFailed ? Colors.red.shade50 : Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    r.statusMessage,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: isFailed
                          ? Colors.red.shade800
                          : Colors.amber.shade900,
                    ),
                  ),
                ),
              ],
              if (r.note.isNotEmpty) ...[
                const SizedBox(height: 5),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Ghi chú: ${r.note}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.amber.shade900,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: onCopy,
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copy'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Xóa',
                    onPressed: onDelete,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 19,
                      color: Colors.red.shade400,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(ScanStatus status) {
    final (Color fg, Color bg, IconData icon) = switch (status) {
      ScanStatus.success => (
          const Color(0xFF15803D),
          const Color(0xFFDCFCE7),
          Icons.check_circle_rounded,
        ),
      ScanStatus.duplicate => (
          const Color(0xFFB45309),
          const Color(0xFFFEF3C7),
          Icons.content_copy_rounded,
        ),
      ScanStatus.failed => (
          const Color(0xFFB91C1C),
          const Color(0xFFFEE2E2),
          Icons.error_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: fg),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: TextStyle(
              color: fg,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
