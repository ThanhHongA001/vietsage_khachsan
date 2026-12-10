import 'package:flutter/material.dart';

import '../../api/model/scan_record.dart';
import 'recent_scan_item_view.dart';

class RecentScansView extends StatelessWidget {
  const RecentScansView({
    super.key,
    required this.totalCount,
    required this.visibleItems,
    required this.isLoading,
    required this.onlyQr,
    required this.formatTime,
    required this.onBack,
    required this.onSelectOnlyQr,
    required this.onRefresh,
    required this.onTapItem,
    required this.onCopyItem,
    required this.onDeleteItem,
  });

  final int totalCount;
  final List<ScanRecord> visibleItems;
  final bool isLoading;
  final bool onlyQr;
  final String Function(DateTime) formatTime;
  final VoidCallback onBack;
  final ValueChanged<bool> onSelectOnlyQr;
  final Future<void> Function() onRefresh;
  final ValueChanged<ScanRecord> onTapItem;
  final ValueChanged<ScanRecord> onCopyItem;
  final ValueChanged<ScanRecord> onDeleteItem;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          title: const Text(
            'Đã quét gần đây',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: onBack,
          ),
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: Row(
                children: [
                  ChoiceChip(
                    label: Text('Tất cả ($totalCount)'),
                    selected: !onlyQr,
                    onSelected: (_) => onSelectOnlyQr(false),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Chỉ mã QR / Mã vạch'),
                    selected: onlyQr,
                    onSelected: (_) => onSelectOnlyQr(true),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : visibleItems.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.qr_code_2_rounded,
                                  size: 64,
                                  color: Colors.blueGrey.shade200,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Chưa có mã QR nào được quét gần đây',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.blueGrey.shade700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Quay lại màn hình camera để quét CCCD, VNeID, Hộ chiếu hoặc mã QR.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.blueGrey.shade400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: onRefresh,
                          child: ListView.separated(
                            padding: const EdgeInsets.all(14),
                            itemCount: visibleItems.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final item = visibleItems[index];
                              return RecentScanItemView(
                                record: item,
                                formattedTime: formatTime(item.scannedAt),
                                onTap: () => onTapItem(item),
                                onCopy: () => onCopyItem(item),
                                onDelete: () => onDeleteItem(item),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
