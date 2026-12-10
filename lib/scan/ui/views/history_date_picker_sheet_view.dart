import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../api/model/history_filter.dart';

class HistoryDatePickerSheetView extends StatelessWidget {
  const HistoryDatePickerSheetView({
    super.key,
    required this.mode,
    required this.minYear,
    required this.yearCount,
    required this.selectedYear,
    required this.selectedMonth,
    required this.daysInCurrentMonth,
    required this.dayController,
    required this.monthController,
    required this.yearController,
    required this.previewLabel,
    required this.onJumpToToday,
    required this.onSelectMode,
    required this.onDayChanged,
    required this.onMonthChanged,
    required this.onYearChanged,
    required this.onSelectAll,
    required this.onConfirm,
  });

  final HistoryDateMode mode;
  final int minYear;
  final int yearCount;
  final int selectedYear;
  final int selectedMonth;
  final int daysInCurrentMonth;
  final FixedExtentScrollController dayController;
  final FixedExtentScrollController monthController;
  final FixedExtentScrollController yearController;
  final String previewLabel;
  final VoidCallback onJumpToToday;
  final ValueChanged<HistoryDateMode> onSelectMode;
  final ValueChanged<int> onDayChanged;
  final ValueChanged<int> onMonthChanged;
  final ValueChanged<int> onYearChanged;
  final VoidCallback onSelectAll;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(
                  Icons.calendar_month_rounded,
                  color: Color(0xFF0F766E),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Chọn thời gian xem lịch sử',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onJumpToToday,
                  child: const Text('Hôm nay'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<HistoryDateMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: HistoryDateMode.day,
                    label: Text('Theo ngày'),
                  ),
                  ButtonSegment(
                    value: HistoryDateMode.month,
                    label: Text('Theo tháng'),
                  ),
                  ButtonSegment(
                    value: HistoryDateMode.year,
                    label: Text('Theo năm'),
                  ),
                ],
                selected: {mode},
                onSelectionChanged: (selection) =>
                    onSelectMode(selection.first),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              height: 185,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  if (mode == HistoryDateMode.day)
                    Expanded(
                      child: CupertinoPicker(
                        key: ValueKey(
                          'day_${mode.name}_$selectedYear-$selectedMonth-${dayController.hashCode}',
                        ),
                        scrollController: dayController,
                        itemExtent: 38,
                        onSelectedItemChanged: (index) =>
                            onDayChanged(index + 1),
                        children: List.generate(
                          daysInCurrentMonth,
                          (i) => Center(
                            child: Text(
                              'Ngày ${(i + 1).toString().padLeft(2, '0')}',
                              style: const TextStyle(fontSize: 16),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (mode == HistoryDateMode.day ||
                      mode == HistoryDateMode.month)
                    Expanded(
                      child: CupertinoPicker(
                        key: ValueKey(
                          'month_${mode.name}_${monthController.hashCode}',
                        ),
                        scrollController: monthController,
                        itemExtent: 38,
                        onSelectedItemChanged: (index) =>
                            onMonthChanged(index + 1),
                        children: List.generate(
                          12,
                          (i) => Center(
                            child: Text(
                              'Tháng ${(i + 1).toString().padLeft(2, '0')}',
                              style: const TextStyle(fontSize: 16),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: CupertinoPicker(
                      key: ValueKey(
                        'year_${mode.name}_${yearController.hashCode}',
                      ),
                      scrollController: yearController,
                      itemExtent: 38,
                      onSelectedItemChanged: (index) =>
                          onYearChanged(minYear + index),
                      children: List.generate(
                        yearCount,
                        (i) => Center(
                          child: Text(
                            'Năm ${minYear + i}',
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Đang chọn: $previewLabel',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF0F766E),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onSelectAll,
                    child: const Text('Tất cả ngày'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: onConfirm,
                    child: const Text('Xem lịch sử'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
