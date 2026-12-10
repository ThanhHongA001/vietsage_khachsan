import 'package:flutter/material.dart';

import '../../api/model/scan_record.dart';
import 'history_record_item_view.dart';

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
    return HistoryRecordItemView(
      record: record,
      formattedTimestamp: formattedTime,
      onTap: onTap,
      onCopy: onCopy,
      onDelete: onDelete,
    );
  }
}
