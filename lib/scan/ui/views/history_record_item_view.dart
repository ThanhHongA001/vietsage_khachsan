import 'package:flutter/material.dart';

import '../../api/model/scan_record.dart';
import '../../api/parsers/cccd_qr_parser.dart';
import '../../api/parsers/qr_detail_parser.dart';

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

  ScanRecord _resolveDisplayRecord(ScanRecord r) {
    if (r.documentType != DocumentType.barcode || r.isFailed) return r;
    final raw = r.rawData.trim().isNotEmpty ? r.rawData : r.documentNumber;
    final parsed = CccdQrParser.parse(raw, scannedAt: r.scannedAt);
    if (parsed.status == CccdQrStatus.success && parsed.record != null) {
      final rec = parsed.record!;
      return r.copyWith(
        documentType: rec.documentType,
        documentNumber: rec.documentNumber,
        oldIdNumber: rec.oldIdNumber,
        fullName: rec.fullName,
        dateOfBirth: rec.dateOfBirth,
        gender: rec.gender,
        nationality: rec.nationality,
        issuingCountry: rec.issuingCountry,
        address: rec.address,
        issueDate: rec.issueDate,
        expiryDate: rec.expiryDate,
      );
    }
    if (parsed.status == CccdQrStatus.malformedDocumentQr &&
        parsed.record != null) {
      final rec = parsed.record!;
      return r.copyWith(
        documentType: rec.documentType,
        documentNumber: rec.documentNumber,
        fullName: rec.fullName,
        dateOfBirth: '',
        gender: '',
        nationality: '',
        scanStatus: ScanStatus.failed,
        statusMessage: parsed.message ?? rec.statusMessage,
      );
    }
    return r;
  }

  @override
  Widget build(BuildContext context) {
    final r = _resolveDisplayRecord(record);
    final isFailed = r.isFailed;
    final isDuplicate = r.isDuplicateStatus;
    final (String typeLabel, Color typeAccent, IconData typeIcon) =
        _resolveDocumentType(r.documentType);
    final borderColor = isFailed
        ? Colors.red.shade200
        : (isDuplicate ? Colors.amber.shade300 : Colors.grey.shade200);

    String guestName = r.fullName.trim();
    if (r.documentType == DocumentType.barcode && !isFailed) {
      final raw = r.rawData.trim().isNotEmpty ? r.rawData : r.documentNumber;
      final detail = QrDetailParser.parse(raw, formatLabel: guestName);
      if (detail.isStructured && detail.categoryLabel.isNotEmpty) {
        guestName = detail.categoryLabel;
      }
    }
    final hasGuestName = guestName.isNotEmpty;
    final displayGuestName = hasGuestName
        ? guestName
        : (isFailed ? 'Không đọc được giấy tờ' : 'Chưa có tên khách');

    final code = r.documentNumber.trim();
    final hasCode = code.isNotEmpty;

    final dob = r.dateOfBirth.trim();
    final hasDob = dob.isNotEmpty;

    final gender = r.gender.trim();
    final hasGender = gender.isNotEmpty;

    final nationality = r.nationality.trim();
    final hasNationality = nationality.isNotEmpty;

    final labelStyle = TextStyle(
      fontSize: 12.5,
      color: Colors.grey.shade600,
    );
    const valueStyle = TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w500,
      color: Color(0xFF1E293B),
    );
    final emptyValueStyle = TextStyle(
      fontSize: 12.5,
      color: Colors.grey.shade400,
    );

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
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row 1: Loại giấy tờ (trái) & Trạng thái (phải) trên cùng 1 dòng
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: _buildTypeBadge(typeLabel, typeAccent, typeIcon),
                  ),
                  const SizedBox(width: 8),
                  _buildStatusBadge(r.scanStatus),
                ],
              ),
              const SizedBox(height: 10),

              // Row 2: Tên khách
              Text(
                displayGuestName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.bold,
                  color: hasGuestName
                      ? const Color(0xFF0F172A)
                      : Colors.grey.shade500,
                ),
              ),
              const SizedBox(height: 5),

              // Row 3: Mã (CCCD / Hộ chiếu / Mã vạch-QR)
              Row(
                children: [
                  Text('Mã: ', style: labelStyle),
                  Expanded(
                    child: Text(
                      hasCode ? code : '—',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: hasCode
                          ? TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: typeAccent,
                            )
                          : TextStyle(
                              fontSize: 13.5,
                              color: Colors.grey.shade400,
                            ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),

              // Row 4: Ngày tháng năm sinh + Giới tính
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: 'Ngày sinh: ', style: labelStyle),
                    TextSpan(
                      text: hasDob ? dob : '—',
                      style: hasDob ? valueStyle : emptyValueStyle,
                    ),
                    TextSpan(text: ' • ', style: labelStyle),
                    TextSpan(text: 'Giới tính: ', style: labelStyle),
                    TextSpan(
                      text: hasGender ? gender : '—',
                      style: hasGender ? valueStyle : emptyValueStyle,
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),

              // Row 5: Quốc tịch
              Row(
                children: [
                  Text('Quốc tịch: ', style: labelStyle),
                  Expanded(
                    child: Text(
                      hasNationality ? nationality : '—',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: hasNationality ? valueStyle : emptyValueStyle,
                    ),
                  ),
                ],
              ),

              // Footer: Thời gian quét (trái) & thao tác Copy / Xóa (phải)
              const Divider(height: 16, thickness: 1, color: Color(0xFFF1F5F9)),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 14,
                    color: Colors.grey.shade500,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      formattedTimestamp,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onCopy,
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copy'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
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
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  (String, Color, IconData) _resolveDocumentType(DocumentType type) {
    return switch (type) {
      DocumentType.cccd => (
          'CCCD / VNeID',
          const Color(0xFF0F766E),
          Icons.badge_outlined,
        ),
      DocumentType.passport => (
          'Hộ chiếu',
          const Color(0xFF0369A1),
          Icons.menu_book_outlined,
        ),
      DocumentType.barcode => (
          'Mã vạch / QR',
          const Color(0xFF7C3AED),
          Icons.qr_code_2_rounded,
        ),
    };
  }

  Widget _buildTypeBadge(String label, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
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
