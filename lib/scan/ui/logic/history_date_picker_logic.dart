import 'package:flutter/material.dart';

import '../../api/model/history_filter.dart';
import '../views/history_date_picker_sheet_view.dart';

/// Interactive bottom sheet allowing the user to pick a specific Day, Month,
/// or Year to filter scan history.
class HistoryDatePickerSheet extends StatefulWidget {
  const HistoryDatePickerSheet({super.key, required this.initialFilter});

  final HistoryDateFilter initialFilter;

  static Future<HistoryDateFilter?> show(
    BuildContext context, {
    required HistoryDateFilter initialFilter,
  }) {
    return showModalBottomSheet<HistoryDateFilter>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => HistoryDatePickerSheet(initialFilter: initialFilter),
    );
  }

  @override
  State<HistoryDatePickerSheet> createState() => _HistoryDatePickerSheetState();
}

class _HistoryDatePickerSheetState extends State<HistoryDatePickerSheet> {
  static const int _minYear = 2020;

  late final int _maxYear;
  late HistoryDateMode _mode;
  late int _selectedYear;
  late int _selectedMonth;
  late int _selectedDay;

  late FixedExtentScrollController _dayCtrl;
  late FixedExtentScrollController _monthCtrl;
  late FixedExtentScrollController _yearCtrl;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _maxYear = now.year + 1;

    final init = widget.initialFilter;
    if (init.isFiltered) {
      _mode = init.mode;
      _selectedYear = init.year.clamp(_minYear, _maxYear);
      _selectedMonth = init.month.clamp(1, 12);
      final maxDay =
          HistoryDateFilter.daysInMonth(_selectedYear, _selectedMonth);
      _selectedDay = init.day.clamp(1, maxDay);
    } else {
      _mode = HistoryDateMode.day;
      _selectedYear = now.year.clamp(_minYear, _maxYear);
      _selectedMonth = now.month;
      _selectedDay = now.day;
    }

    _dayCtrl = FixedExtentScrollController(initialItem: _selectedDay - 1);
    _monthCtrl = FixedExtentScrollController(initialItem: _selectedMonth - 1);
    _yearCtrl =
        FixedExtentScrollController(initialItem: _selectedYear - _minYear);
  }

  @override
  void dispose() {
    _dayCtrl.dispose();
    _monthCtrl.dispose();
    _yearCtrl.dispose();
    super.dispose();
  }

  void _disposeLater(FixedExtentScrollController controller) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.dispose();
    });
  }

  void _syncDayControllerForMonthChange() {
    final maxDay =
        HistoryDateFilter.daysInMonth(_selectedYear, _selectedMonth);
    if (_selectedDay > maxDay) {
      _selectedDay = maxDay;
    }
    final oldDay = _dayCtrl;
    _dayCtrl = FixedExtentScrollController(initialItem: _selectedDay - 1);
    _disposeLater(oldDay);
  }

  void _rebuildAllControllers() {
    final oldDay = _dayCtrl;
    final oldMonth = _monthCtrl;
    final oldYear = _yearCtrl;
    _dayCtrl = FixedExtentScrollController(initialItem: _selectedDay - 1);
    _monthCtrl = FixedExtentScrollController(initialItem: _selectedMonth - 1);
    _yearCtrl =
        FixedExtentScrollController(initialItem: _selectedYear - _minYear);
    _disposeLater(oldDay);
    _disposeLater(oldMonth);
    _disposeLater(oldYear);
  }

  void _jumpToToday() {
    final now = DateTime.now();
    setState(() {
      _mode = HistoryDateMode.day;
      _selectedYear = now.year.clamp(_minYear, _maxYear);
      _selectedMonth = now.month;
      _selectedDay = now.day;
      _rebuildAllControllers();
    });
  }

  HistoryDateFilter _buildSelectedFilter() {
    switch (_mode) {
      case HistoryDateMode.day:
        return HistoryDateFilter.day(
          _selectedYear,
          _selectedMonth,
          _selectedDay,
        );
      case HistoryDateMode.month:
        return HistoryDateFilter.month(_selectedYear, _selectedMonth);
      case HistoryDateMode.year:
        return HistoryDateFilter.year(_selectedYear);
      case HistoryDateMode.all:
        return const HistoryDateFilter.all();
    }
  }

  @override
  Widget build(BuildContext context) {
    final daysInCurrentMonth =
        HistoryDateFilter.daysInMonth(_selectedYear, _selectedMonth);
    final yearCount = _maxYear - _minYear + 1;
    final preview = _buildSelectedFilter();

    return HistoryDatePickerSheetView(
      mode: _mode,
      minYear: _minYear,
      yearCount: yearCount,
      selectedYear: _selectedYear,
      selectedMonth: _selectedMonth,
      daysInCurrentMonth: daysInCurrentMonth,
      dayController: _dayCtrl,
      monthController: _monthCtrl,
      yearController: _yearCtrl,
      previewLabel: preview.buttonLabel,
      onJumpToToday: _jumpToToday,
      onSelectMode: (mode) {
        setState(() {
          _mode = mode;
          _rebuildAllControllers();
        });
      },
      onDayChanged: (day) => setState(() => _selectedDay = day),
      onMonthChanged: (month) {
        setState(() {
          _selectedMonth = month;
          _syncDayControllerForMonthChange();
        });
      },
      onYearChanged: (year) {
        setState(() {
          _selectedYear = year;
          _syncDayControllerForMonthChange();
        });
      },
      onSelectAll: () =>
          Navigator.of(context).pop(const HistoryDateFilter.all()),
      onConfirm: () => Navigator.of(context).pop(_buildSelectedFilter()),
    );
  }
}
