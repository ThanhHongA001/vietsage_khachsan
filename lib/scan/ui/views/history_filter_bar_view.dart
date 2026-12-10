import 'package:flutter/material.dart';

import '../../api/model/history_filter.dart';

class HistoryFilterBarView extends StatelessWidget {
  const HistoryFilterBarView({
    super.key,
    required this.searchController,
    required this.selectedFilter,
    required this.dateFilter,
    required this.selectedStatusFilter,
    required this.statusCounts,
    required this.visibleRecordCount,
    required this.isExporting,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onSelectFilter,
    required this.onOpenDatePicker,
    required this.onClearDateFilter,
    required this.onSelectStatusFilter,
    required this.onExportExcel,
    required this.onExportCsv,
  });

  final TextEditingController searchController;
  final HistoryFilter selectedFilter;
  final HistoryDateFilter dateFilter;
  final HistoryStatusFilter selectedStatusFilter;
  final Map<HistoryStatusFilter, int> statusCounts;
  final int visibleRecordCount;
  final bool isExporting;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<HistoryFilter> onSelectFilter;
  final VoidCallback onOpenDatePicker;
  final VoidCallback onClearDateFilter;
  final ValueChanged<HistoryStatusFilter> onSelectStatusFilter;
  final VoidCallback onExportExcel;
  final VoidCallback onExportCsv;

  @override
  Widget build(BuildContext context) {
    const brandTeal = Color(0xFF0F766E);
    final isTypeFiltered = selectedFilter != HistoryFilter.all;
    final isDateFiltered = dateFilter.isFiltered;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Tìm theo tên, số CCCD, hộ chiếu, ghi chú...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      onPressed: onClearSearch,
                      icon: const Icon(Icons.clear_rounded),
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFFF1F5F9),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              // Left: Dropdown menu for document type
              Expanded(
                flex: 10,
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: isTypeFiltered
                        ? const Color(0xFFCCFBF1).withValues(alpha: 0.65)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isTypeFiltered
                          ? brandTeal.withValues(alpha: 0.45)
                          : Colors.transparent,
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<HistoryFilter>(
                      value: selectedFilter,
                      isExpanded: true,
                      borderRadius: BorderRadius.circular(14),
                      icon: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: isTypeFiltered
                            ? brandTeal
                            : Colors.blueGrey.shade600,
                      ),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight:
                            isTypeFiltered ? FontWeight.w700 : FontWeight.w600,
                        color: isTypeFiltered
                            ? brandTeal
                            : const Color(0xFF1E293B),
                      ),
                      items: HistoryFilter.values.map((item) {
                        return DropdownMenuItem<HistoryFilter>(
                          value: item,
                          child: Text(
                            item.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value == null || value == selectedFilter) return;
                        onSelectFilter(value);
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Right: Date / Month / Year button
              Expanded(
                flex: 11,
                child: Material(
                  color: isDateFiltered
                      ? const Color(0xFFCCFBF1).withValues(alpha: 0.65)
                      : const Color(0xFFF1F5F9),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: isDateFiltered
                          ? brandTeal.withValues(alpha: 0.45)
                          : Colors.transparent,
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: onOpenDatePicker,
                    child: Container(
                      height: 44,
                      padding: EdgeInsets.only(
                        left: 11,
                        right: isDateFiltered ? 4 : 10,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_month_rounded,
                            size: 18,
                            color: isDateFiltered
                                ? brandTeal
                                : Colors.blueGrey.shade600,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              dateFilter.buttonLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: isDateFiltered
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: isDateFiltered
                                    ? brandTeal
                                    : const Color(0xFF1E293B),
                              ),
                            ),
                          ),
                          if (isDateFiltered)
                            InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: onClearDateFilter,
                              child: const Padding(
                                padding: EdgeInsets.all(6),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: brandTeal,
                                ),
                              ),
                            )
                          else
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 20,
                              color: Colors.blueGrey.shade600,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: HistoryStatusFilter.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final item = HistoryStatusFilter.values[index];
                final selected = selectedStatusFilter == item;
                final count = statusCounts[item] ?? 0;
                final Color chipColor = switch (item) {
                  HistoryStatusFilter.all => const Color(0xFF0F766E),
                  HistoryStatusFilter.success => const Color(0xFF15803D),
                  HistoryStatusFilter.duplicate => const Color(0xFFD97706),
                  HistoryStatusFilter.failed => const Color(0xFFDC2626),
                };

                return ChoiceChip(
                  label: Text('${item.label} ($count)'),
                  selected: selected,
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? chipColor : const Color(0xFF475569),
                  ),
                  selectedColor: chipColor.withValues(alpha: 0.14),
                  backgroundColor: const Color(0xFFF1F5F9),
                  side: BorderSide(
                    color: selected
                        ? chipColor.withValues(alpha: 0.45)
                        : Colors.transparent,
                  ),
                  onSelected: (_) {
                    if (selectedStatusFilter == item) return;
                    onSelectStatusFilter(item);
                  },
                );
              },
            ),
          ),
          if (visibleRecordCount > 0) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: isExporting ? null : onExportExcel,
                    icon: const Icon(Icons.table_view_rounded, size: 18),
                    label: Text(
                      'Xuất Excel ($visibleRecordCount)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      softWrap: false,
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isExporting ? null : onExportCsv,
                    icon: const Icon(Icons.file_download_outlined, size: 18),
                    label: const Text(
                      'Xuất CSV',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      softWrap: false,
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
