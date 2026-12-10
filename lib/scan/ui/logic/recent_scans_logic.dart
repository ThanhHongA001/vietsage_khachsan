import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../api/database_service.dart';
import '../../api/model/scan_record.dart';
import '../views/history_failed_record_dialog_view.dart';
import '../views/recent_scans_view.dart';
import 'scan_result_logic.dart';

/// Dedicated screen opened from "QR gần đây" on the live scanner screen.
/// Shows the list of recently scanned QR codes and documents with quick copy
/// and tap-to-inspect details.
class RecentScansScreen extends StatefulWidget {
  const RecentScansScreen({super.key});

  static Future<bool?> open(BuildContext context) {
    return Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const RecentScansScreen()),
    );
  }

  @override
  State<RecentScansScreen> createState() => _RecentScansScreenState();
}

class _RecentScansScreenState extends State<RecentScansScreen> {
  final DateFormat _timeFmt = DateFormat('dd/MM/yyyy HH:mm');
  List<ScanRecord> _items = [];
  bool _isLoading = true;
  bool _onlyQr = false;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final recent = await DatabaseService.instance.getRecent(limit: 50);
    if (!mounted) return;
    setState(() {
      _items = recent;
      _isLoading = false;
    });
  }

  List<ScanRecord> get _visibleItems {
    if (!_onlyQr) return _items;
    return _items.where((r) {
      return r.scanSource == ScanSource.cccdQr ||
          r.scanSource == ScanSource.barcode ||
          r.documentType == DocumentType.barcode;
    }).toList();
  }

  Future<void> _openDetail(ScanRecord record) async {
    if (record.isFailed) {
      final localFile =
          record.imagePath.isNotEmpty && File(record.imagePath).existsSync()
              ? File(record.imagePath)
              : null;
      await showDialog<void>(
        context: context,
        builder: (ctx) => HistoryFailedRecordDialogView(
          record: record,
          formattedTimestamp: _timeFmt.format(record.scannedAt),
          localImageFile: localFile,
          onDelete: record.id != null
              ? () {
                  Navigator.pop(ctx);
                  _deleteItem(record);
                }
              : null,
          onClose: () => Navigator.pop(ctx),
        ),
      );
      return;
    }
    final updated = await ScanResultScreen.open(
      context,
      record: record,
      isEditingExisting: true,
      isDuplicateToday: record.isDuplicateStatus,
    );
    if (updated != null) {
      _hasChanges = true;
      await _load();
    }
  }

  void _copyItem(ScanRecord record) {
    Clipboard.setData(ClipboardData(text: record.toCopyableText()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã copy thông tin!'),
        duration: Duration(milliseconds: 1400),
      ),
    );
  }

  Future<void> _deleteItem(ScanRecord record) async {
    if (record.id == null) return;
    await DatabaseService.instance.delete(record.id!);
    _hasChanges = true;
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return RecentScansView(
      totalCount: _items.length,
      visibleItems: _visibleItems,
      isLoading: _isLoading,
      onlyQr: _onlyQr,
      formatTime: _timeFmt.format,
      onBack: () => Navigator.of(context).pop(_hasChanges),
      onSelectOnlyQr: (onlyQr) => setState(() => _onlyQr = onlyQr),
      onRefresh: _load,
      onTapItem: _openDetail,
      onCopyItem: _copyItem,
      onDeleteItem: _deleteItem,
    );
  }
}
