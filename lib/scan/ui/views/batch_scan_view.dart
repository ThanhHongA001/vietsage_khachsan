import 'package:flutter/material.dart';

import '../../api/model/auth_session.dart';
import '../../api/model/batch_scan_item.dart';
import 'batch_scan_bottom_bar_view.dart';
import 'batch_scan_empty_view.dart';
import 'batch_scan_header_view.dart';
import 'batch_scan_item_view.dart';
import 'batch_scan_progress_banner_view.dart';
import 'batch_scan_push_banner_view.dart';

class BatchScanView extends StatelessWidget {
  const BatchScanView({
    super.key,
    required this.hasItems,
    required this.isScanning,
    required this.isSaving,
    required this.isExporting,
    required this.isPushingBatch,
    required this.isLoggedIn,
    required this.showPushBanner,
    required this.totalImagesQueued,
    required this.processedImagesCount,
    required this.totalProcessedImages,
    required this.totalItemsCount,
    required this.successCount,
    required this.duplicateCount,
    required this.failedCount,
    required this.exportableCount,
    required this.pushableCount,
    required this.unsavedCount,
    required this.lastPushedGuestCount,
    this.lastPushResult,
    required this.missingFieldLabels,
    required this.selectedFilter,
    required this.skipDuplicates,
    required this.filteredItems,
    required this.onCancelScan,
    required this.onPickImagesNew,
    required this.onPickImagesAppend,
    required this.onClearBatch,
    required this.onSelectFilter,
    required this.onToggleSkipDuplicates,
    required this.onPushBatchToPc,
    required this.onSaveAllToHistory,
    required this.onExportExcel,
    required this.onExportCsv,
    required this.onCopyAll,
    required this.onOpenItemDetail,
    required this.onCopyItem,
    required this.onRemoveItem,
  });

  final bool hasItems;
  final bool isScanning;
  final bool isSaving;
  final bool isExporting;
  final bool isPushingBatch;
  final bool isLoggedIn;
  final bool showPushBanner;
  final int totalImagesQueued;
  final int processedImagesCount;
  final int totalProcessedImages;
  final int totalItemsCount;
  final int successCount;
  final int duplicateCount;
  final int failedCount;
  final int exportableCount;
  final int pushableCount;
  final int unsavedCount;
  final int lastPushedGuestCount;
  final MobilePushResult? lastPushResult;
  final List<String> missingFieldLabels;
  final BatchResultFilter selectedFilter;
  final bool skipDuplicates;
  final List<BatchScanItem> filteredItems;
  final VoidCallback onCancelScan;
  final VoidCallback onPickImagesNew;
  final VoidCallback onPickImagesAppend;
  final VoidCallback onClearBatch;
  final ValueChanged<BatchResultFilter> onSelectFilter;
  final ValueChanged<bool> onToggleSkipDuplicates;
  final VoidCallback onPushBatchToPc;
  final VoidCallback onSaveAllToHistory;
  final VoidCallback onExportExcel;
  final VoidCallback onExportCsv;
  final VoidCallback onCopyAll;
  final ValueChanged<BatchScanItem> onOpenItemDetail;
  final ValueChanged<BatchScanItem> onCopyItem;
  final ValueChanged<BatchScanItem> onRemoveItem;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Quét hàng loạt',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (hasItems && !isScanning) ...[
            if (isLoggedIn && pushableCount > 0)
              IconButton(
                tooltip: 'Đẩy cả đoàn lên Box Check-in PC',
                onPressed: isPushingBatch ? null : onPushBatchToPc,
                icon: isPushingBatch
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(
                        Icons.send_to_mobile_rounded,
                        color: Color(0xFF0F766E),
                      ),
              ),
            IconButton(
              tooltip: 'Thêm ảnh vào danh sách',
              onPressed: onPickImagesAppend,
              icon: const Icon(Icons.add_photo_alternate_outlined),
            ),
            IconButton(
              tooltip: 'Xóa danh sách hiện tại',
              onPressed: onClearBatch,
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          if (isScanning)
            BatchScanProgressBannerView(
              processedCount: processedImagesCount,
              totalCount: totalImagesQueued,
              onCancel: onCancelScan,
            ),
          if (hasItems)
            BatchScanHeaderView(
              totalImages: totalProcessedImages,
              totalItems: totalItemsCount,
              successCount: successCount,
              duplicateCount: duplicateCount,
              failedCount: failedCount,
              selectedFilter: selectedFilter,
              skipDuplicates: skipDuplicates,
              onSelectFilter: onSelectFilter,
              onToggleSkipDuplicates: onToggleSkipDuplicates,
            ),
          if (showPushBanner)
            BatchScanPushBannerView(
              isPushing: isPushingBatch,
              pushableCount: pushableCount,
              lastPushedGuestCount: lastPushedGuestCount,
              lastPushResult: lastPushResult,
              missingFieldLabels: missingFieldLabels,
              onPushToPc: onPushBatchToPc,
            ),
          Expanded(
            child: !hasItems && !isScanning
                ? BatchScanEmptyView(onPickImages: onPickImagesNew)
                : filteredItems.isEmpty
                    ? Center(
                        child: Text(
                          'Không có mục nào trong bộ lọc này.',
                          style: TextStyle(color: Colors.blueGrey.shade500),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                        itemCount: filteredItems.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = filteredItems[index];
                          final isSuccess =
                              item.status == BatchItemStatus.success &&
                                  item.record != null;
                          return BatchScanItemView(
                            item: item,
                            onTap: isSuccess
                                ? () => onOpenItemDetail(item)
                                : null,
                            onCopy: isSuccess ? () => onCopyItem(item) : null,
                            onRemove: () => onRemoveItem(item),
                          );
                        },
                      ),
          ),
          if (exportableCount > 0 && !isScanning)
            BatchScanBottomBarView(
              exportableCount: exportableCount,
              unsavedCount: unsavedCount,
              isSaving: isSaving,
              isExporting: isExporting,
              canPushToPc: isLoggedIn && pushableCount > 0,
              onSaveAll: onSaveAllToHistory,
              onExportExcel: onExportExcel,
              onPushToPc: onPushBatchToPc,
              onExportCsv: onExportCsv,
              onCopyAll: onCopyAll,
              onPickNewBatch: onPickImagesNew,
            ),
        ],
      ),
    );
  }
}
