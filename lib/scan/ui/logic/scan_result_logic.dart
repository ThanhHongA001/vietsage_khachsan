import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../api/database_service.dart';
import '../../api/model/auth_session.dart';
import '../../api/model/scan_record.dart';
import '../../api/parsers/cccd_qr_parser.dart';
import '../../api/parsers/qr_detail_parser.dart';
import '../../api/vietsage_api_service.dart';
import '../views/scan_result_field_item_view.dart';
import '../views/scan_result_view.dart';

/// Dedicated full-screen page shown immediately after a successful scan
/// (CCCD / VNeID / Passport / Barcode / QR) or when opening a history record.
class ScanResultScreen extends StatefulWidget {
  const ScanResultScreen({
    super.key,
    required this.initialRecord,
    this.isEditingExisting = false,
    this.autoSaved = false,
    this.isDuplicateToday = false,
    this.apiService,
  });

  final ScanRecord initialRecord;
  final bool isEditingExisting;
  final bool autoSaved;
  final bool isDuplicateToday;
  final VietSageApiService? apiService;

  static Future<ScanRecord?> open(
    BuildContext context, {
    required ScanRecord record,
    bool isEditingExisting = false,
    bool autoSaved = false,
    bool isDuplicateToday = false,
  }) {
    return Navigator.of(context).push<ScanRecord>(
      MaterialPageRoute(
        builder: (_) => ScanResultScreen(
          initialRecord: record,
          isEditingExisting: isEditingExisting,
          autoSaved: autoSaved,
          isDuplicateToday: isDuplicateToday,
        ),
      ),
    );
  }

  @override
  State<ScanResultScreen> createState() => _ScanResultScreenState();
}

class _ScanResultScreenState extends State<ScanResultScreen> {
  late ScanRecord _effectiveRecord;
  bool _detailsChanged = false;
  late final QrParsedDetail? _qrDetail;
  late final TextEditingController _noteCtrl;
  late String _lastSavedNote;
  Timer? _noteSaveDebounce;

  bool _isClosing = false;
  bool _noteAutoSavedBadge = false;
  bool _isPushingToPc = false;
  MobilePushResult? _pushResult;

  VietSageApiService get _api =>
      widget.apiService ?? VietSageApiService.instance;

  bool get _canPushToPc =>
      _api.isLoggedIn && _effectiveRecord.documentType != DocumentType.barcode;

  @override
  void initState() {
    super.initState();
    final r = widget.initialRecord;
    final resolved = _resolveRecord(r);
    _effectiveRecord = resolved.record;
    _qrDetail = resolved.qrDetail;

    _noteCtrl = TextEditingController(text: r.note);
    _lastSavedNote = r.note.trim();

    // A newly scanned record is already validated and persisted by the
    // scanner flow. Send it to the active Check-in box automatically so the
    // operator does not need a second confirmation tap.
    if (widget.autoSaved) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pushToPc();
      });
    }
  }

  static ({ScanRecord record, QrParsedDetail? qrDetail}) _resolveRecord(
    ScanRecord r,
  ) {
    if (r.documentType != DocumentType.barcode) {
      return (record: r, qrDetail: null);
    }

    final recovered = CccdQrParser.recoverRecord(r);
    if (recovered.changed && !recovered.record.isFailed) {
      return (record: recovered.record, qrDetail: null);
    }

    final raw = r.rawData.trim().isNotEmpty ? r.rawData : r.documentNumber;
    return (
      record: r,
      qrDetail: QrDetailParser.parse(raw, formatLabel: r.fullName),
    );
  }

  Future<void> _pushToPc() async {
    if (_isPushingToPc || !_canPushToPc) return;
    setState(() => _isPushingToPc = true);

    final record = _effectiveRecord;
    final result = await _api.pushScanRecord(
      record,
      includeRawQr: !_detailsChanged,
    );
    if (!mounted) return;

    setState(() {
      _isPushingToPc = false;
      if (identical(record, _effectiveRecord)) _pushResult = result;
    });

    if (result.delivered) {
      await HapticFeedback.mediumImpact();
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

  @override
  void dispose() {
    _noteSaveDebounce?.cancel();
    _noteCtrl.dispose();
    super.dispose();
  }

  ScanRecord _buildUpdatedRecord() {
    return (_detailsChanged ? _effectiveRecord : widget.initialRecord).copyWith(
      note: _noteCtrl.text.trim(),
    );
  }

  void _editDetails(ScanRecord record) {
    setState(() {
      _effectiveRecord = record;
      _detailsChanged = true;
      _pushResult = null;
    });
  }

  void _onNoteChanged(String _) {
    if (_noteAutoSavedBadge) {
      setState(() => _noteAutoSavedBadge = false);
    }
    _noteSaveDebounce?.cancel();
    if (widget.initialRecord.id == null) return;
    _noteSaveDebounce = Timer(const Duration(milliseconds: 450), () {
      _persistNoteIfChanged(showBadge: true);
    });
  }

  Future<ScanRecord?> _persistNoteIfChanged({bool showBadge = false}) async {
    final trimmed = _noteCtrl.text.trim();
    if (trimmed == _lastSavedNote && !_detailsChanged) return null;

    final updated = _buildUpdatedRecord();
    if (updated.id != null) {
      await DatabaseService.instance.update(updated);
      _lastSavedNote = trimmed;
      if (showBadge && mounted) {
        setState(() => _noteAutoSavedBadge = true);
      }
      return updated;
    }
    return updated;
  }

  Future<void> _closeScreen() async {
    if (_isClosing) return;
    _isClosing = true;
    _noteSaveDebounce?.cancel();
    try {
      final saved = await _persistNoteIfChanged();
      final resultRecord =
          saved ??
          (_noteCtrl.text.trim() != widget.initialRecord.note.trim()
              ? _buildUpdatedRecord()
              : null);
      if (mounted) {
        Navigator.of(context).pop(resultRecord);
      }
    } finally {
      _isClosing = false;
    }
  }

  void _copyAll() {
    final String text;
    final qrDetail = _qrDetail;
    if (_effectiveRecord.documentType == DocumentType.barcode &&
        qrDetail != null &&
        qrDetail.isStructured) {
      final buffer = StringBuffer();
      buffer.writeln('Loại: ${qrDetail.categoryLabel}');
      for (final field in qrDetail.fields) {
        buffer.writeln('${field.label}: ${field.value}');
      }
      final note = _noteCtrl.text.trim();
      if (note.isNotEmpty) buffer.writeln('Ghi chú: $note');
      buffer.write(
        'Thời gian quét: ${DateFormat('dd/MM/yyyy HH:mm').format(_effectiveRecord.scannedAt)}',
      );
      text = buffer.toString();
    } else {
      text = _effectiveRecord
          .copyWith(note: _noteCtrl.text.trim())
          .toCopyableText();
    }
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã copy toàn bộ thông tin!'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _copySingle(String label, String value) {
    if (value.trim().isEmpty) return;
    Clipboard.setData(ClipboardData(text: value.trim()));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã copy $label'),
        duration: const Duration(milliseconds: 1400),
      ),
    );
  }

  static IconData _iconForQrField(QrFieldKind kind) {
    switch (kind) {
      case QrFieldKind.code:
        return Icons.numbers_rounded;
      case QrFieldKind.category:
        return Icons.category_outlined;
      case QrFieldKind.bank:
        return Icons.account_balance_rounded;
      case QrFieldKind.account:
        return Icons.credit_card_rounded;
      case QrFieldKind.money:
        return Icons.payments_outlined;
      case QrFieldKind.note:
        return Icons.description_outlined;
      case QrFieldKind.person:
        return Icons.person_rounded;
      case QrFieldKind.phone:
        return Icons.phone_outlined;
      case QrFieldKind.email:
        return Icons.email_outlined;
      case QrFieldKind.organization:
        return Icons.business_rounded;
      case QrFieldKind.address:
        return Icons.location_on_outlined;
      case QrFieldKind.link:
        return Icons.link_rounded;
      case QrFieldKind.domain:
        return Icons.language_rounded;
      case QrFieldKind.wifi:
        return Icons.wifi_rounded;
      case QrFieldKind.password:
        return Icons.key_rounded;
      case QrFieldKind.security:
        return Icons.shield_outlined;
      case QrFieldKind.date:
        return Icons.event_outlined;
      case QrFieldKind.location:
        return Icons.my_location_rounded;
      case QrFieldKind.info:
        return Icons.info_outline_rounded;
    }
  }

  List<ScanResultFieldItem> _buildInfoItems(ScanRecord r) {
    final isPassport = r.documentType == DocumentType.passport;
    final isBarcode = r.documentType == DocumentType.barcode;

    if (isBarcode) {
      final parsed =
          _qrDetail ??
          QrDetailParser.parse(
            r.rawData.trim().isNotEmpty ? r.rawData : r.documentNumber,
            formatLabel: r.fullName,
          );
      return parsed.fields
          .map(
            (f) => ScanResultFieldItem(
              label: f.label,
              value: f.value,
              icon: _iconForQrField(f.kind),
              bold: f.bold,
            ),
          )
          .toList();
    }

    return [
      ScanResultFieldItem(
        label: isPassport ? 'Số hộ chiếu' : 'Số CCCD / Định danh',
        value: r.documentNumber,
        onEdit: (value) => _editDetails(r.copyWith(documentNumber: value)),
        icon: Icons.numbers_rounded,
        bold: true,
      ),
      ScanResultFieldItem(
        label: 'Họ và tên',
        value: r.fullName,
        onEdit: (value) => _editDetails(r.copyWith(fullName: value)),
        icon: Icons.person_rounded,
        bold: true,
      ),
      ScanResultFieldItem(
        label: 'Ngày sinh',
        value: r.dateOfBirth,
        onEdit: (value) => _editDetails(r.copyWith(dateOfBirth: value)),
        icon: Icons.cake_outlined,
      ),
      ScanResultFieldItem(
        label: 'Giới tính',
        value: r.gender,
        onEdit: (value) => _editDetails(r.copyWith(gender: value)),
        icon: Icons.wc_rounded,
      ),
      ScanResultFieldItem(
        label: 'Quốc tịch',
        value: r.nationality,
        onEdit: (value) => _editDetails(r.copyWith(nationality: value)),
        icon: Icons.public_rounded,
      ),
      ScanResultFieldItem(
        label: 'Nơi cư trú',
        value: r.address,
        onEdit: (value) => _editDetails(r.copyWith(address: value)),
        icon: Icons.location_on_outlined,
      ),
      ScanResultFieldItem(
        label: isPassport ? 'Số CCCD / Cá nhân' : 'Số CMND cũ',
        value: r.oldIdNumber,
        onEdit: (value) => _editDetails(r.copyWith(oldIdNumber: value)),
        icon: Icons.credit_card_outlined,
      ),
      ScanResultFieldItem(
        label: 'Ngày cấp',
        value: r.issueDate,
        onEdit: (value) => _editDetails(r.copyWith(issueDate: value)),
        icon: Icons.event_available_outlined,
      ),
      ScanResultFieldItem(
        label: 'Có giá trị đến',
        value: r.expiryDate,
        onEdit: (value) => _editDetails(r.copyWith(expiryDate: value)),
        icon: Icons.event_busy_outlined,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final r = _effectiveRecord;
    final isPassport = r.documentType == DocumentType.passport;
    final isBarcode = r.documentType == DocumentType.barcode;

    final Color accent;
    if (isPassport) {
      accent = const Color(0xFF0369A1);
    } else if (isBarcode) {
      accent = const Color(0xFF7C3AED);
    } else {
      accent = const Color(0xFF0F766E);
    }

    final timeStr = DateFormat('dd/MM/yyyy HH:mm:ss').format(r.scannedAt);
    final infoItems = _buildInfoItems(r);
    final qrDetail = _qrDetail;
    final subtitleLabel = isBarcode && qrDetail != null && qrDetail.isStructured
        ? qrDetail.categoryLabel
        : r.documentType.label;
    final missingLabels = (_pushResult?.missingBcaFields ?? const [])
        .map(_bcaFieldLabel)
        .toList();

    return ScanResultView(
      isEditingExisting: widget.isEditingExisting,
      isBarcode: isBarcode,
      isDuplicateToday: widget.isDuplicateToday,
      accent: accent,
      subtitleLabel: subtitleLabel,
      timeStr: timeStr,
      infoItems: infoItems,
      canPushToPc: _canPushToPc,
      isPushingToPc: _isPushingToPc,
      pushResult: _pushResult,
      missingFieldLabels: missingLabels,
      noteController: _noteCtrl,
      noteAutoSavedBadge: _noteAutoSavedBadge,
      onClose: _closeScreen,
      onCopyAll: _copyAll,
      onCopyField: _copySingle,
      onPushToPc: _pushToPc,
      onNoteChanged: _onNoteChanged,
    );
  }
}
