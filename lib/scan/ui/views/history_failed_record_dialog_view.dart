import 'dart:io';

import 'package:flutter/material.dart';

import '../../api/model/scan_record.dart';

class HistoryFailedRecordDialogView extends StatelessWidget {
  const HistoryFailedRecordDialogView({
    super.key,
    required this.record,
    required this.formattedTimestamp,
    this.localImageFile,
    this.onDelete,
    required this.onClose,
  });

  final ScanRecord record;
  final String formattedTimestamp;
  final File? localImageFile;
  final VoidCallback? onDelete;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: Colors.red.shade700),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Chi tiết quét thất bại',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (localImageFile != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  localImageFile!,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              record.fullName.isNotEmpty
                  ? record.fullName
                  : 'Không đọc được giấy tờ',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Nguồn: ${record.scanSource.label}',
              style: TextStyle(fontSize: 13, color: Colors.blueGrey.shade700),
            ),
            const SizedBox(height: 4),
            Text(
              'Thời gian: $formattedTimestamp',
              style: TextStyle(fontSize: 13, color: Colors.blueGrey.shade700),
            ),
            if (record.statusMessage.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Text(
                  record.statusMessage,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.red.shade900,
                  ),
                ),
              ),
            ],
            if (record.imagePath.isNotEmpty && localImageFile == null) ...[
              const SizedBox(height: 8),
              Text(
                'Ảnh đã lưu: ${record.imagePath}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.blueGrey.shade600,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (onDelete != null)
          TextButton(
            onPressed: onDelete,
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            child: const Text('Xóa bản ghi'),
          ),
        FilledButton(
          onPressed: onClose,
          child: const Text('Đóng'),
        ),
      ],
    );
  }
}
