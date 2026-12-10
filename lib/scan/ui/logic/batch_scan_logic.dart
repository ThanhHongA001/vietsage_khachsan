import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import '../../api/database_service.dart';
import '../../api/document_analyzer.dart';
import '../../api/export_service.dart';
import '../../api/model/auth_session.dart';
import '../../api/model/batch_scan_item.dart';
import '../../api/model/scan_record.dart';
import '../../api/vietsage_api_service.dart';
import '../views/batch_scan_view.dart';
import 'scan_result_logic.dart';

class BatchScanScreen extends StatefulWidget {
  const BatchScanScreen({
    super.key,
    this.isActive = true,
    required this.onRecordsSaved,
    this.pickImages,
    this.analyzeFile,
    this.insertRecord,
    this.insertRecordResult,
    this.insertStatusLog,
    this.apiService,
  });

  final bool isActive;
  final VoidCallback onRecordsSaved;
  final Future<List<XFile>> Function()? pickImages;
  final Future<ImageAnalysisResult> Function(String filePath)? analyzeFile;
  final Future<ScanRecord> Function(ScanRecord record)? insertRecord;
  final Future<InsertScanResult> Function(ScanRecord record)? insertRecordResult;
  final Future<void> Function(ScanRecord record)? insertStatusLog;
  final VietSageApiService? apiService;

  @override
  State<BatchScanScreen> createState() => _BatchScanScreenState();
}

class _BatchScanScreenState extends State<BatchScanScreen> {
  final ImagePicker _picker = ImagePicker();
  BarcodeScanner? _barcodeScanner;
  TextRecognizer? _textRecognizer;

  final List<BatchScanItem> _items = [];
  final Set<String> _processedImagePaths = {};

  bool _isScanning = false;
  bool _cancelRequested = false;
  bool _isSaving = false;
  bool _isExporting = false;
  bool _isPushingBatch = false;
  bool _skipDuplicates = true;
  bool _hasCompletedFlow = false;
  bool _clearWhenIdle = false;

  MobilePushResult? _lastPushResult;
  int _lastPushedGuestCount = 0;

  int _totalImagesQueued = 0;
  int _processedImagesCount = 0;
  BatchResultFilter _filter = BatchResultFilter.all;

  VietSageApiService get _api =>
      widget.apiService ?? VietSageApiService.instance;

  @override
  void initState() {
    super.initState();
    if (widget.analyzeFile == null) {
      _barcodeScanner = BarcodeScanner(formats: [BarcodeFormat.all]);
      _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    }
  }

  @override
  void didUpdateWidget(covariant BatchScanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive && !widget.isActive) {
      if (!_isScanning &&
          !_isPushingBatch &&
          _hasCompletedFlow &&
          _items.isNotEmpty) {
        _resetBatchFields();
      } else if (_isScanning || _isPushingBatch) {
        _clearWhenIdle = true;
      }
    } else if (!oldWidget.isActive && widget.isActive) {
      _clearWhenIdle = false;
    }
  }

  @override
  void dispose() {
    _cancelRequested = true;
    _barcodeScanner?.close();
    _textRecognizer?.close();
    super.dispose();
  }

  void _maybeClearAfterFlowEnds() {
    if (mounted &&
        _clearWhenIdle &&
        !widget.isActive &&
        !_isScanning &&
        !_isPushingBatch) {
      _clearWhenIdle = false;
      _clearBatch();
    }
  }

  Future<InsertScanResult> _persistRecord(ScanRecord record) async {
    final resultInserter = widget.insertRecordResult;
    if (resultInserter != null) {
      return resultInserter(record);
    }
    final inserter = widget.insertRecord;
    if (inserter != null) {
      final saved = await inserter(record);
      return InsertScanResult(record: saved, isDuplicateToday: false);
    }
    return DatabaseService.instance.insertIfNotDuplicateToday(record);
  }

  Future<void> _persistStatusLog(ScanRecord record) async {
    final statusLogger = widget.insertStatusLog;
    if (statusLogger != null) {
      await statusLogger(record);
      return;
    }
    if (widget.insertRecord != null || widget.insertRecordResult != null) {
      return;
    }
    try {
      await DatabaseService.instance.insertStatusLog(record);
    } catch (e) {
      debugPrint('VietSageScan batch status log error: $e');
    }
  }

  Future<ImageAnalysisResult> _runAnalyzeFile(String filePath) {
    final analyzer = widget.analyzeFile;
    if (analyzer != null) return analyzer(filePath);
    return DocumentAnalyzer.analyzeFile(
      filePath: filePath,
      barcodeScanner: _barcodeScanner!,
      textRecognizer: _textRecognizer!,
      includeOcrFallback: true,
    );
  }

  void _recomputeDuplicates() {
    final seenKeys = <String>{};
    for (final item in _items) {
      if (item.status == BatchItemStatus.success && item.record != null) {
        final key = item.dedupeKey;
        if (item.isDuplicateInHistoryToday) {
          item.isDuplicate = true;
        } else if (key.isNotEmpty && !seenKeys.add(key)) {
          item.isDuplicate = true;
        } else {
          item.isDuplicate = false;
        }
      } else {
        item.isDuplicate = false;
      }
    }
  }

  List<BatchScanItem> get _successItems =>
      _items.where((e) => e.status == BatchItemStatus.success).toList();

  List<BatchScanItem> get _duplicateItems => _items
      .where((e) => e.status == BatchItemStatus.success && e.isDuplicate)
      .toList();

  List<BatchScanItem> get _failedItems =>
      _items.where((e) => e.status == BatchItemStatus.failed).toList();

  List<BatchScanItem> get _exportableItems => _items.where((e) {
        if (e.status != BatchItemStatus.success || e.record == null) {
          return false;
        }
        if (_skipDuplicates && e.isDuplicate) return false;
        return true;
      }).toList();

  List<ScanRecord> _collectUniquePushableRecords(
    Iterable<BatchScanItem> items, {
    Set<String>? excludeKeys,
  }) {
    final seen = <String>{...?excludeKeys};
    final records = <ScanRecord>[];
    for (final item in items) {
      final rec = item.record;
      if (item.status != BatchItemStatus.success || rec == null) continue;
      if (rec.documentType == DocumentType.barcode) continue;
      final key = item.dedupeKey;
      if (rec.documentNumber.trim().isNotEmpty && !seen.add(key)) continue;
      records.add(rec);
    }
    return records;
  }

  List<ScanRecord> get _pushableRecords =>
      _collectUniquePushableRecords(_items);

  List<BatchScanItem> get _filteredItems {
    switch (_filter) {
      case BatchResultFilter.all:
        return _items;
      case BatchResultFilter.success:
        return _successItems;
      case BatchResultFilter.duplicate:
        return _duplicateItems;
      case BatchResultFilter.failed:
        return _failedItems;
    }
  }

  Future<void> _pickAndScanImages({required bool append}) async {
    if (_isScanning) return;

    List<XFile> picked;
    try {
      picked = await (widget.pickImages?.call() ?? _picker.pickMultiImage());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể mở thư viện ảnh: $e')),
        );
      }
      return;
    }

    if (picked.isEmpty || !mounted) return;

    final seenKeys = <String>{
      if (append)
        for (final item in _items)
          if (item.status == BatchItemStatus.success &&
              item.dedupeKey.isNotEmpty)
            item.dedupeKey,
    };
    final existingPushKeys = <String>{
      if (append)
        for (final item in _items)
          if (item.status == BatchItemStatus.success &&
              item.record != null &&
              item.record!.documentType != DocumentType.barcode &&
              item.record!.documentNumber.trim().isNotEmpty)
            item.dedupeKey,
    };

    setState(() {
      if (!append) {
        _items.clear();
        _processedImagePaths.clear();
        _filter = BatchResultFilter.all;
        _lastPushResult = null;
        _lastPushedGuestCount = 0;
      }
      _isScanning = true;
      _hasCompletedFlow = false;
      _cancelRequested = false;
      _totalImagesQueued = picked.length;
      _processedImagesCount = 0;
    });

    int autoSavedCount = 0;
    int statusLoggedCount = 0;
    final newItemsThisRun = <BatchScanItem>[];

    for (final xfile in picked) {
      if (_cancelRequested || !mounted) break;

      final filePath = xfile.path;
      final fileName = p.basename(filePath);
      _processedImagePaths.add(filePath);

      try {
        final result = await _runAnalyzeFile(filePath);
        if (!mounted) break;

        if (result.hasRecords) {
          final newItems = <BatchScanItem>[];
          bool imageChangedHistory = false;

          for (final rec in result.records) {
            final key =
                '${rec.documentType.code}:${rec.documentNumber.trim().toUpperCase()}';
            var isDuplicate = key.isNotEmpty && !seenKeys.add(key);
            bool isDuplicateInHistoryToday = false;

            ScanRecord finalRecord = rec;
            bool savedToHistory = false;
            if (!_skipDuplicates || !isDuplicate) {
              try {
                final insertResult = await _persistRecord(
                  rec.copyWith(imagePath: filePath),
                );
                finalRecord = insertResult.record;
                if (insertResult.isDuplicateToday) {
                  isDuplicateInHistoryToday = true;
                  isDuplicate = true;
                  savedToHistory = false;
                  await _persistStatusLog(
                    rec.copyWith(
                      id: null,
                      scanStatus: ScanStatus.duplicate,
                      statusMessage: 'Đã quét trùng trong ngày ($fileName)',
                      imagePath: filePath,
                      scannedAt: DateTime.now(),
                    ),
                  );
                  statusLoggedCount++;
                  imageChangedHistory = true;
                } else {
                  savedToHistory = finalRecord.id != null;
                  if (savedToHistory) {
                    autoSavedCount++;
                    imageChangedHistory = true;
                  }
                }
              } catch (e) {
                debugPrint('VietSageScan batch auto-save error: $e');
              }
            } else {
              await _persistStatusLog(
                rec.copyWith(
                  id: null,
                  scanStatus: ScanStatus.duplicate,
                  statusMessage: 'Trùng trong lô ảnh ($fileName)',
                  imagePath: filePath,
                  scannedAt: DateTime.now(),
                ),
              );
              statusLoggedCount++;
              imageChangedHistory = true;
            }

            newItems.add(
              BatchScanItem(
                imagePath: filePath,
                fileName: fileName,
                status: BatchItemStatus.success,
                record: finalRecord,
                isDuplicate: isDuplicate,
                isDuplicateInHistoryToday: isDuplicateInHistoryToday,
                isSavedToHistory: savedToHistory,
              ),
            );
          }

          newItemsThisRun.addAll(newItems);
          if (!mounted) break;
          setState(() {
            _items.addAll(newItems);
            _processedImagesCount++;
            _recomputeDuplicates();
          });
          if (imageChangedHistory) {
            widget.onRecordsSaved();
          }
        } else {
          final errMsg = result.warningMessage ??
              'Không tìm thấy mã QR / mã vạch / giấy tờ trong ảnh này.';
          await _persistStatusLog(
            ScanRecord(
              documentType: DocumentType.cccd,
              scanSource: ScanSource.gallery,
              documentNumber: '',
              fullName: fileName,
              scanStatus: ScanStatus.failed,
              statusMessage: errMsg,
              imagePath: filePath,
              scannedAt: DateTime.now(),
            ),
          );
          statusLoggedCount++;
          if (!mounted) break;
          setState(() {
            _items.add(
              BatchScanItem(
                imagePath: filePath,
                fileName: fileName,
                status: BatchItemStatus.failed,
                errorMessage: errMsg,
              ),
            );
            _processedImagesCount++;
            _recomputeDuplicates();
          });
          widget.onRecordsSaved();
        }
      } catch (e) {
        if (!mounted) break;
        final errMsg = 'Lỗi xử lý ảnh: $e';
        await _persistStatusLog(
          ScanRecord(
            documentType: DocumentType.cccd,
            scanSource: ScanSource.gallery,
            documentNumber: '',
            fullName: fileName,
            scanStatus: ScanStatus.failed,
            statusMessage: errMsg,
            imagePath: filePath,
            scannedAt: DateTime.now(),
          ),
        );
        statusLoggedCount++;
        if (!mounted) break;
        setState(() {
          _items.add(
            BatchScanItem(
              imagePath: filePath,
              fileName: fileName,
              status: BatchItemStatus.failed,
              errorMessage: errMsg,
            ),
          );
          _processedImagesCount++;
        });
        widget.onRecordsSaved();
      }
    }

    if (mounted) {
      setState(() {
        _isScanning = false;
        _cancelRequested = false;
      });
      if (autoSavedCount > 0 || statusLoggedCount > 0) {
        widget.onRecordsSaved();
      }

      final recordsToAutoPush = _api.isLoggedIn
          ? _collectUniquePushableRecords(
              append ? newItemsThisRun : _items,
              excludeKeys: append ? existingPushKeys : null,
            )
          : const <ScanRecord>[];

      if (recordsToAutoPush.isNotEmpty) {
        await _pushBatchToPc(
          recordsOverride: recordsToAutoPush,
          isAuto: true,
        );
      } else if (autoSavedCount > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Đã tự động lưu $autoSavedCount kết quả vào Lịch sử!',
            ),
            backgroundColor: const Color(0xFF0F766E),
          ),
        );
        HapticFeedback.mediumImpact();
      }

      if (mounted) {
        _hasCompletedFlow = _items.isNotEmpty;
        _maybeClearAfterFlowEnds();
      }
    }
  }

  Future<void> _saveAllToHistory() async {
    final candidates =
        _exportableItems.where((e) => !e.isSavedToHistory).toList();
    if (candidates.isEmpty || _isSaving) {
      if (mounted && _exportableItems.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tất cả kết quả hợp lệ đã được lưu vào Lịch sử.'),
          ),
        );
      }
      return;
    }

    setState(() => _isSaving = true);
    int savedCount = 0;
    try {
      for (final item in candidates) {
        final rec = item.record;
        if (rec == null) continue;
        final insertResult = await _persistRecord(rec);
        item.record = insertResult.record;
        if (insertResult.isDuplicateToday) {
          item.isDuplicateInHistoryToday = true;
          item.isDuplicate = true;
          item.isSavedToHistory = false;
        } else {
          item.isSavedToHistory = insertResult.record.id != null;
          if (item.isSavedToHistory) {
            savedCount++;
          }
        }
      }
      if (savedCount > 0) {
        widget.onRecordsSaved();
      }
      await HapticFeedback.mediumImpact();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã lưu $savedCount bản ghi vào Lịch sử quét!'),
            backgroundColor: const Color(0xFF0F766E),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi khi lưu lịch sử: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pushBatchToPc({
    List<ScanRecord>? recordsOverride,
    bool isAuto = false,
  }) async {
    final records = recordsOverride ?? _pushableRecords;
    if (records.isEmpty || _isPushingBatch || !_api.isLoggedIn) return;
    setState(() {
      _isPushingBatch = true;
      _lastPushedGuestCount = records.length;
    });
    try {
      final res = await _api.pushBatchRecords(records);
      if (!mounted) return;
      setState(() {
        _isPushingBatch = false;
        _lastPushResult = res;
      });
      if (res.delivered) {
        await HapticFeedback.mediumImpact();
        if (!mounted) return;
        final pushedCount =
            res.guestCount > 0 ? res.guestCount : records.length;
        final target = (res.targetLabel != null && res.targetLabel!.isNotEmpty)
            ? res.targetLabel!
            : 'Box Check-in PC';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã đẩy $pushedCount khách vào $target!'),
            backgroundColor: const Color(0xFF0F766E),
          ),
        );
      } else if (!isAuto) {
        if (res.isNoActiveCheckInBox) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Máy tính chưa mở hộp Check-in. Hãy mở phòng trên PC rồi bấm Gửi lại.',
              ),
              backgroundColor: Color(0xFFD97706),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text(res.errorMessage ?? 'Không thể đẩy dữ liệu lên PC.'),
              backgroundColor: Colors.red.shade700,
            ),
          );
        }
      }
    } finally {
      if (mounted && _isPushingBatch) {
        setState(() => _isPushingBatch = false);
      }
      _maybeClearAfterFlowEnds();
    }
  }

  static String _bcaFieldLabel(String field) {
    switch (field) {
      case 'displayName':
        return 'Họ và tên';
      case 'identityNumber':
        return 'Số giấy tờ';
      case 'dateOfBirth':
        return 'Ngày sinh';
      case 'gender':
        return 'Giới tính';
      case 'nationality':
        return 'Quốc tịch';
      case 'residencePlace':
        return 'Nơi cư trú';
      default:
        return field;
    }
  }

  Future<void> _exportExcel() async {
    final records = _exportableItems.map((e) => e.record!).toList();
    if (records.isEmpty || _isExporting) return;
    setState(() => _isExporting = true);
    try {
      await ExportService.instance.exportAndShareExcel(records);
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
    final records = _exportableItems.map((e) => e.record!).toList();
    if (records.isEmpty || _isExporting) return;
    setState(() => _isExporting = true);
    try {
      await ExportService.instance.exportAndShareCsv(records);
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

  void _copyAllResults() {
    final records = _exportableItems.map((e) => e.record!).toList();
    if (records.isEmpty) return;
    final buffer = StringBuffer();
    for (int i = 0; i < records.length; i++) {
      if (i > 0) buffer.writeln('\n--------------------\n');
      buffer.writeln('#${i + 1}');
      buffer.write(records[i].toCopyableText());
    }
    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã copy toàn bộ ${records.length} kết quả!'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _copyItem(BatchScanItem item) {
    final r = item.record;
    if (r == null) return;
    Clipboard.setData(ClipboardData(text: r.toCopyableText()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã copy kết quả!'),
        duration: Duration(milliseconds: 1200),
      ),
    );
  }

  Future<void> _openItemDetail(BatchScanItem item) async {
    final record = item.record;
    if (record == null) return;
    final updated = await ScanResultScreen.open(
      context,
      record: record,
      isEditingExisting: item.isSavedToHistory && record.id != null,
    );
    if (updated != null && mounted) {
      setState(() {
        item.record = updated;
        item.isSavedToHistory = updated.id != null;
        _recomputeDuplicates();
      });
      widget.onRecordsSaved();
    }
  }

  void _removeItem(BatchScanItem item) {
    setState(() {
      _items.remove(item);
      _recomputeDuplicates();
      if (_pushableRecords.isEmpty) {
        _lastPushResult = null;
        _lastPushedGuestCount = 0;
      }
    });
  }

  void _resetBatchFields() {
    _items.clear();
    _processedImagePaths.clear();
    _totalImagesQueued = 0;
    _processedImagesCount = 0;
    _filter = BatchResultFilter.all;
    _lastPushResult = null;
    _lastPushedGuestCount = 0;
    _hasCompletedFlow = false;
    _clearWhenIdle = false;
  }

  void _clearBatch() {
    setState(_resetBatchFields);
  }

  @override
  Widget build(BuildContext context) {
    final hasItems = _items.isNotEmpty;
    final exportableCount = _exportableItems.length;
    final pushableCount = _pushableRecords.length;
    final unsavedCount =
        _exportableItems.where((e) => !e.isSavedToHistory).length;
    final showPushBanner = !_isScanning &&
        _api.isLoggedIn &&
        (_isPushingBatch || _lastPushResult != null || pushableCount > 0);
    final missingLabels = (_lastPushResult?.missingBcaFields ?? const [])
        .map(_bcaFieldLabel)
        .toList();

    return BatchScanView(
      hasItems: hasItems,
      isScanning: _isScanning,
      isSaving: _isSaving,
      isExporting: _isExporting,
      isPushingBatch: _isPushingBatch,
      isLoggedIn: _api.isLoggedIn,
      showPushBanner: showPushBanner,
      totalImagesQueued: _totalImagesQueued,
      processedImagesCount: _processedImagesCount,
      totalProcessedImages: _processedImagePaths.length,
      totalItemsCount: _items.length,
      successCount: _successItems.length,
      duplicateCount: _duplicateItems.length,
      failedCount: _failedItems.length,
      exportableCount: exportableCount,
      pushableCount: pushableCount,
      unsavedCount: unsavedCount,
      lastPushedGuestCount: _lastPushedGuestCount,
      lastPushResult: _lastPushResult,
      missingFieldLabels: missingLabels,
      selectedFilter: _filter,
      skipDuplicates: _skipDuplicates,
      filteredItems: _filteredItems,
      onCancelScan: () => setState(() => _cancelRequested = true),
      onPickImagesNew: () => _pickAndScanImages(append: false),
      onPickImagesAppend: () => _pickAndScanImages(append: true),
      onClearBatch: _clearBatch,
      onSelectFilter: (filter) => setState(() => _filter = filter),
      onToggleSkipDuplicates: (value) =>
          setState(() => _skipDuplicates = value),
      onPushBatchToPc: _pushBatchToPc,
      onSaveAllToHistory: _saveAllToHistory,
      onExportExcel: _exportExcel,
      onExportCsv: _exportCsv,
      onCopyAll: _copyAllResults,
      onOpenItemDetail: _openItemDetail,
      onCopyItem: _copyItem,
      onRemoveItem: _removeItem,
    );
  }
}
