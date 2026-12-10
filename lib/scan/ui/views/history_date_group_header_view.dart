import 'package:flutter/material.dart';

import '../../api/model/scan_record.dart';

class HistoryDateGroup {
  const HistoryDateGroup({
    required this.title,
    required this.items,
  });

  final String title;
  final List<ScanRecord> items;
}

class HistoryDateGroupHeaderView extends StatelessWidget {
  const HistoryDateGroupHeaderView({
    super.key,
    required this.title,
    required this.itemCount,
    required this.isFirstGroup,
  });

  final String title;
  final int itemCount;
  final bool isFirstGroup;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(4, isFirstGroup ? 2 : 14, 4, 8),
      child: Row(
        children: [
          Icon(
            Icons.event_note_rounded,
            size: 16,
            color: Colors.blueGrey.shade600,
          ),
          const SizedBox(width: 6),
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
              color: Colors.blueGrey.shade700,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
            decoration: BoxDecoration(
              color: Colors.blueGrey.shade100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$itemCount',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: Colors.blueGrey.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
