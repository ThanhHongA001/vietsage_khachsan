import 'scan_record.dart';

enum BatchResultFilter { all, success, duplicate, failed }

enum BatchItemStatus { success, failed }

/// One decoded result (or failure) produced from an uploaded image in a batch.
class BatchScanItem {
  BatchScanItem({
    required this.imagePath,
    required this.fileName,
    required this.status,
    this.record,
    this.errorMessage,
    this.isDuplicate = false,
    this.isDuplicateInHistoryToday = false,
    this.isSavedToHistory = false,
  });

  final String imagePath;
  final String fileName;
  final BatchItemStatus status;
  ScanRecord? record;
  final String? errorMessage;
  bool isDuplicate;
  bool isDuplicateInHistoryToday;
  bool isSavedToHistory;

  String get dedupeKey {
    final r = record;
    if (r == null) return '';
    return '${r.documentType.code}:${r.documentNumber.trim().toUpperCase()}';
  }
}
