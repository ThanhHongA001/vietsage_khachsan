import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../api/database_service.dart';
import '../../api/export_service.dart';
import '../../api/model/history_filter.dart';
import '../../api/model/scan_record.dart';
import '../views/history_date_group_header_view.dart';
import '../views/history_delete_confirm_dialog_view.dart';
import '../views/history_failed_record_dialog_view.dart';
import '../views/history_view.dart';
import 'account_settings_logic.dart';
import 'history_date_picker_logic.dart';
import 'scan_result_logic.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.refreshTick,
    required this.onCountChanged,
    this.onLogout,
  });

  final int refreshTick;
  final ValueChanged<int> onCountChanged;
  final VoidCallback? onLogout;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final DateFormat _timeFmt = DateFormat('HH:mm');
  final DateFormat _dateFmt = DateFormat('dd/MM/yyyy');

  List<ScanRecord> _baseRecords = [];
  List<ScanRecord> _visibleRecords = [];
  List<HistoryDateGroup> _groupedRecords = [];
  Map<HistoryStatusFilter, int> _statusCounts = const {
    HistoryStatusFilter.all: 0,
    HistoryStatusFilter.success: 0,
    HistoryStatusFilter.duplicate: 0,
    HistoryStatusFilter.failed: 0,
  };
  HistoryFilter _filter = HistoryFilter.all;
  HistoryStatusFilter _statusFilter = HistoryStatusFilter.all;
  HistoryDateFilter _dateFilter = const HistoryDateFilter.all();
  bool _isLoading = true;
  bool _isExporting = false;
  int _loadGeneration = 0;
  Timer? _searchDebounce;

  void _rebuildDerivedState() {
    int success = 0;
    int duplicate = 0;
    int failed = 0;
    final visible = <ScanRecord>[];

    for (final r in _baseRecords) {
      switch (r.scanStatus) {
        case ScanStatus.success:
          success++;
          if (_statusFilter == HistoryStatusFilter.all ||
              _statusFilter == HistoryStatusFilter.success) {
            visible.add(r);
          }
        case ScanStatus.duplicate:
          duplicate++;
          if (_statusFilter == HistoryStatusFilter.all ||
              _statusFilter == HistoryStatusFilter.duplicate) {
            visible.add(r);
          }
        case ScanStatus.failed:
          failed++;
          if (_statusFilter == HistoryStatusFilter.all ||
              _statusFilter == HistoryStatusFilter.failed) {
            visible.add(r);
          }
      }
    }

    _statusCounts = {
      HistoryStatusFilter.all: _baseRecords.length,
      HistoryStatusFilter.success: success,
      HistoryStatusFilter.duplicate: duplicate,
      HistoryStatusFilter.failed: failed,
    };
    _visibleRecords = visible;
    _groupedRecords = _groupByDate(visible);
  }

  @override
  void initState() {
    super.initState();
    _loadRecords();
  }

  @override
  void didUpdateWidget(covariant HistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTick != oldWidget.refreshTick) {
      _loadRecords();
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openDateFilterPicker() async {
    final picked = await HistoryDatePickerSheet.show(
      context,
      initialFilter: _dateFilter,
    );
    if (picked != null && mounted) {
      setState(() => _dateFilter = picked);
      await _loadRecords();
    }
  }

  Future<void> _clearDateFilter() async {
    setState(() => _dateFilter = const HistoryDateFilter.all());
    await _loadRecords();
  }

  void _onSearchChanged(String _) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 220), () {
      _loadRecords(showLoadingSpinner: false);
    });
  }

  Future<void> _loadRecords({bool showLoadingSpinner = true}) async {
    final generation = ++_loadGeneration;
    if (showLoadingSpinner && mounted && !_isLoading) {
      setState(() => _isLoading = true);
    }

    DocumentType? docType;
    if (_filter == HistoryFilter.cccd) docType = DocumentType.cccd;
    if (_filter == HistoryFilter.passport) docType = DocumentType.passport;
    if (_filter == HistoryFilter.barcode) docType = DocumentType.barcode;

    final (fromDate, toDateExclusive) = _dateFilter.resolveBounds();

    final listFuture = DatabaseService.instance.getAll(
      query: _searchCtrl.text,
      documentType: docType,
      fromDate: fromDate,
      toDateExclusive: toDateExclusive,
    );
    final totalCountFuture = DatabaseService.instance.getTotalCount();
    final list = await listFuture;
    final totalCount = await totalCountFuture;

    if (mounted && generation == _loadGeneration) {
      setState(() {
        _baseRecords = list;
        _rebuildDerivedState();
        _isLoading = false;
      });
      widget.onCountChanged(totalCount);
    }
  }

  Future<void> _exportExcel() async {
    if (_visibleRecords.isEmpty || _isExporting) return;
    setState(() => _isExporting = true);
    try {
      await ExportService.instance.exportAndShareExcel(_visibleRecords);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi xuất Excel: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportCsv() async {
    if (_visibleRecords.isEmpty || _isExporting) return;
    setState(() => _isExporting = true);
    try {
      await ExportService.instance.exportAndShareCsv(_visibleRecords);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi xuất CSV: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _openDetail(ScanRecord record) async {
    if (record.isFailed) {
      await _showFailedRecordDialog(record);
      return;
    }
    final updated = await ScanResultScreen.open(
      context,
      record: record,
      isEditingExisting: true,
      isDuplicateToday: record.isDuplicateStatus,
    );
    if (updated != null) {
      await _loadRecords();
    }
  }

  String _formatTimestamp(DateTime dt) =>
      '${_timeFmt.format(dt)} • ${_dateFmt.format(dt)}';

  Future<void> _showFailedRecordDialog(ScanRecord record) async {
    final localFile =
        record.imagePath.isNotEmpty && File(record.imagePath).existsSync()
            ? File(record.imagePath)
            : null;

    await showDialog<void>(
      context: context,
      builder: (ctx) => HistoryFailedRecordDialogView(
        record: record,
        formattedTimestamp: _formatTimestamp(record.scannedAt),
        localImageFile: localFile,
        onDelete: () {
          Navigator.pop(ctx);
          _deleteRecord(record);
        },
        onClose: () => Navigator.pop(ctx),
      ),
    );
  }

  void _copyRecord(ScanRecord record) {
    Clipboard.setData(ClipboardData(text: record.toCopyableText()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã copy thông tin!'),
        duration: Duration(milliseconds: 1400),
      ),
    );
  }

  Future<void> _deleteRecord(ScanRecord record) async {
    if (record.id == null) return;
    final displayName =
        record.fullName.isNotEmpty ? record.fullName : record.documentNumber;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => HistoryDeleteConfirmDialogView(
        recordDisplayName: displayName,
        onCancel: () => Navigator.pop(ctx, false),
        onConfirm: () => Navigator.pop(ctx, true),
      ),
    );
    if (confirmed == true) {
      await DatabaseService.instance.delete(record.id!);
      await _loadRecords();
    }
  }

  String _dateGroupTitle(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(dt.year, dt.month, dt.day);
    final dateStr = _dateFmt.format(dt);
    if (day == today) return 'Hôm nay • $dateStr';
    if (day == today.subtract(const Duration(days: 1))) {
      return 'Hôm qua • $dateStr';
    }
    return 'Ngày $dateStr';
  }

  List<HistoryDateGroup> _groupByDate(List<ScanRecord> records) {
    final groups = <String, List<ScanRecord>>{};
    for (final r in records) {
      final key = _dateGroupTitle(r.scannedAt);
      groups.putIfAbsent(key, () => []).add(r);
    }
    return groups.entries
        .map((e) => HistoryDateGroup(title: e.key, items: e.value))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return HistoryView(
      searchController: _searchCtrl,
      selectedFilter: _filter,
      dateFilter: _dateFilter,
      selectedStatusFilter: _statusFilter,
      statusCounts: _statusCounts,
      groupedRecords: _groupedRecords,
      visibleRecordCount: _visibleRecords.length,
      isLoading: _isLoading,
      isExporting: _isExporting,
      formatTimestamp: _formatTimestamp,
      onSearchChanged: _onSearchChanged,
      onClearSearch: () {
        _searchDebounce?.cancel();
        _searchCtrl.clear();
        _loadRecords(showLoadingSpinner: false);
      },
      onSelectFilter: (value) {
        setState(() => _filter = value);
        _loadRecords();
      },
      onOpenDatePicker: _openDateFilterPicker,
      onClearDateFilter: _clearDateFilter,
      onSelectStatusFilter: (status) => setState(() {
        _statusFilter = status;
        _rebuildDerivedState();
      }),
      onExportExcel: _exportExcel,
      onExportCsv: _exportCsv,
      onOpenAccountSettings: () =>
          AccountSettingsSheet.show(context, onLogout: widget.onLogout),
      onRefresh: _loadRecords,
      onTapRecord: _openDetail,
      onCopyRecord: _copyRecord,
      onDeleteRecord: _deleteRecord,
    );
  }
}
