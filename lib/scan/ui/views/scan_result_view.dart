import 'package:flutter/material.dart';

import '../../api/model/auth_session.dart';
import 'scan_result_field_item_view.dart';
import 'scan_result_push_banner_view.dart';

class ScanResultView extends StatelessWidget {
  const ScanResultView({
    super.key,
    required this.isEditingExisting,
    required this.isBarcode,
    required this.isDuplicateToday,
    required this.accent,
    required this.subtitleLabel,
    required this.timeStr,
    required this.infoItems,
    required this.canPushToPc,
    required this.isPushingToPc,
    this.pushResult,
    required this.missingFieldLabels,
    required this.noteController,
    required this.noteAutoSavedBadge,
    required this.onClose,
    required this.onCopyAll,
    required this.onCopyField,
    required this.onPushToPc,
    required this.onNoteChanged,
  });

  final bool isEditingExisting;
  final bool isBarcode;
  final bool isDuplicateToday;
  final Color accent;
  final String subtitleLabel;
  final String timeStr;
  final List<ScanResultFieldItem> infoItems;
  final bool canPushToPc;
  final bool isPushingToPc;
  final MobilePushResult? pushResult;
  final List<String> missingFieldLabels;
  final TextEditingController noteController;
  final bool noteAutoSavedBadge;
  final VoidCallback onClose;
  final VoidCallback onCopyAll;
  final void Function(String label, String value) onCopyField;
  final VoidCallback onPushToPc;
  final ValueChanged<String> onNoteChanged;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onClose();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: onClose,
          ),
          title: Text(
            isEditingExisting ? 'Thông tin chi tiết' : 'Kết quả nhận diện',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              tooltip: 'Copy toàn bộ',
              onPressed: onCopyAll,
              icon: const Icon(Icons.copy_all_rounded),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            if (canPushToPc) ...[
              ScanResultPushBannerView(
                accent: accent,
                isPushing: isPushingToPc,
                pushResult: pushResult,
                missingFieldLabels: missingFieldLabels,
                onPushToPc: onPushToPc,
              ),
              const SizedBox(height: 12),
            ],
            if (isDuplicateToday) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 17,
                      color: Color(0xFF475569),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Đã quét hôm nay • Không tính trùng',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Read-only Scanned Details Card (1 info per full-width row)
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isBarcode
                                    ? 'Thông tin mã vạch / QR'
                                    : 'Thông tin giấy tờ',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$subtitleLabel • $timeStr',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.lock_outline_rounded,
                                size: 13,
                                color: Color(0xFF64748B),
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Chỉ đọc',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (int i = 0; i < infoItems.length; i++) ...[
                      if (i > 0)
                        const Divider(height: 1, color: Color(0xFFF1F5F9)),
                      ScanResultFieldItemView(
                        item: infoItems[i],
                        accent: accent,
                        onCopy: () => onCopyField(
                          infoItems[i].label,
                          infoItems[i].value,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Editable Hotel Note Card
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.edit_note_rounded,
                          size: 20,
                          color: accent,
                        ),
                        const SizedBox(width: 6),
                        const Expanded(
                          child: Text(
                            'Ghi chú',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        if (noteAutoSavedBadge)
                          Text(
                            'Đã tự động lưu',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: accent,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: noteController,
                      onChanged: onNoteChanged,
                      minLines: 2,
                      maxLines: 5,
                      textInputAction: TextInputAction.newline,
                      style: const TextStyle(
                        fontSize: 15,
                        color: Color(0xFF0F172A),
                      ),
                      decoration: InputDecoration(
                        hintText:
                            'Nhập ghi chú (VD: số phòng, ngày nhận phòng, yêu cầu...)',
                        hintStyle: TextStyle(
                          color: Colors.blueGrey.shade400,
                          fontSize: 14,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: accent, width: 1.5),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onClose,
                icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
                label: const Text(
                  'Quét tiếp',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
