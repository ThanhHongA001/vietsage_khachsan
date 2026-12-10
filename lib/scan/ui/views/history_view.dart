import 'package:flutter/material.dart';

import '../../api/model/history_filter.dart';
import '../../api/model/scan_record.dart';
import 'history_date_group_header_view.dart';
import 'history_filter_bar_view.dart';
import 'history_record_item_view.dart';

class HistoryView extends StatelessWidget {
  const HistoryView({
    super.key,
    required this.searchController,
    required this.selectedFilter,
    required this.dateFilter,
    required this.selectedStatusFilter,
    required this.statusCounts,
    required this.groupedRecords,
    required this.visibleRecordCount,
    required this.isLoading,
    required this.isExporting,
    required this.formatTimestamp,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onSelectFilter,
    required this.onOpenDatePicker,
    required this.onClearDateFilter,
    required this.onSelectStatusFilter,
    required this.onExportExcel,
    required this.onExportCsv,
    required this.onOpenAccountSettings,
    required this.onRefresh,
    required this.onTapRecord,
    required this.onCopyRecord,
    required this.onDeleteRecord,
  });

  final TextEditingController searchController;
  final HistoryFilter selectedFilter;
  final HistoryDateFilter dateFilter;
  final HistoryStatusFilter selectedStatusFilter;
  final Map<HistoryStatusFilter, int> statusCounts;
  final List<HistoryDateGroup> groupedRecords;
  final int visibleRecordCount;
  final bool isLoading;
  final bool isExporting;
  final String Function(DateTime) formatTimestamp;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<HistoryFilter> onSelectFilter;
  final VoidCallback onOpenDatePicker;
  final VoidCallback onClearDateFilter;
  final ValueChanged<HistoryStatusFilter> onSelectStatusFilter;
  final VoidCallback onExportExcel;
  final VoidCallback onExportCsv;
  final VoidCallback onOpenAccountSettings;
  final Future<void> Function() onRefresh;
  final ValueChanged<ScanRecord> onTapRecord;
  final ValueChanged<ScanRecord> onCopyRecord;
  final ValueChanged<ScanRecord> onDeleteRecord;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Lịch sử quét',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (visibleRecordCount > 0)
            PopupMenuButton<String>(
              tooltip: 'Xuất file',
              icon: isExporting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.ios_share_rounded),
              onSelected: (value) {
                if (value == 'excel') onExportExcel();
                if (value == 'csv') onExportCsv();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'excel',
                  child: ListTile(
                    leading: Icon(
                      Icons.table_chart_outlined,
                      color: Color(0xFF0F766E),
                    ),
                    title: Text('Xuất file Excel (.xlsx)'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: 'csv',
                  child: ListTile(
                    leading: Icon(
                      Icons.description_outlined,
                      color: Color(0xFF0369A1),
                    ),
                    title: Text('Xuất file CSV (UTF-8)'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          IconButton(
            tooltip: 'Tài khoản & Khách sạn',
            onPressed: onOpenAccountSettings,
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          HistoryFilterBarView(
            searchController: searchController,
            selectedFilter: selectedFilter,
            dateFilter: dateFilter,
            selectedStatusFilter: selectedStatusFilter,
            statusCounts: statusCounts,
            visibleRecordCount: visibleRecordCount,
            isExporting: isExporting,
            onSearchChanged: onSearchChanged,
            onClearSearch: onClearSearch,
            onSelectFilter: onSelectFilter,
            onOpenDatePicker: onOpenDatePicker,
            onClearDateFilter: onClearDateFilter,
            onSelectStatusFilter: onSelectStatusFilter,
            onExportExcel: onExportExcel,
            onExportCsv: onExportCsv,
          ),
          const Divider(height: 1),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : visibleRecordCount == 0
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.folder_open_rounded,
                                size: 64,
                                color: Colors.blueGrey.shade200,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                !dateFilter.isFiltered
                                    ? 'Chưa có bản ghi nào'
                                    : 'Không có lịch sử trong ${dateFilter.periodDescription}',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.blueGrey.shade700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                !dateFilter.isFiltered
                                    ? 'Chuyển sang tab "Quét ngay" hoặc "Quét hàng loạt" để lưu lịch sử.'
                                    : 'Hãy chọn ngày / tháng / năm khác hoặc xem lại toàn bộ lịch sử.',
                                textAlign: TextAlign.center,
                                style:
                                    TextStyle(color: Colors.blueGrey.shade400),
                              ),
                              if (dateFilter.isFiltered) ...[
                                const SizedBox(height: 12),
                                TextButton.icon(
                                  onPressed: onClearDateFilter,
                                  icon: const Icon(Icons.restart_alt_rounded),
                                  label: const Text('Xem tất cả thời gian'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: onRefresh,
                        child: _buildVirtualizedHistoryList(),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildVirtualizedHistoryList() {
    final entries = <_HistoryListEntry>[];
    for (int i = 0; i < groupedRecords.length; i++) {
      final group = groupedRecords[i];
      entries.add(
        _HistoryListEntry.header(
          title: group.title,
          itemCount: group.items.length,
          isFirstGroup: i == 0,
        ),
      );
      for (final record in group.items) {
        entries.add(_HistoryListEntry.record(record));
      }
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        if (entry.record == null) {
          return HistoryDateGroupHeaderView(
            title: entry.headerTitle!,
            itemCount: entry.headerCount,
            isFirstGroup: entry.isFirstGroup,
          );
        }
        final r = entry.record!;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: HistoryRecordItemView(
            record: r,
            formattedTimestamp: formatTimestamp(r.scannedAt),
            onTap: () => onTapRecord(r),
            onCopy: () => onCopyRecord(r),
            onDelete: () => onDeleteRecord(r),
          ),
        );
      },
    );
  }
}

class _HistoryListEntry {
  const _HistoryListEntry.header({
    required String title,
    required int itemCount,
    required this.isFirstGroup,
  })  : headerTitle = title,
        headerCount = itemCount,
        record = null;

  const _HistoryListEntry.record(this.record)
      : headerTitle = null,
        headerCount = 0,
        isFirstGroup = false;

  final String? headerTitle;
  final int headerCount;
  final bool isFirstGroup;
  final ScanRecord? record;
}
