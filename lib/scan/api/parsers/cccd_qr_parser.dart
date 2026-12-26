import 'dart:convert';

import '../model/scan_record.dart';
import 'mrz_parser.dart';
import 'native_scan.dart';

enum CccdQrStatus { success, vneidEncryptedQr, malformedDocumentQr, invalid }

class CccdQrParseResult {
  const CccdQrParseResult({required this.status, this.record, this.message});

  final CccdQrStatus status;
  final ScanRecord? record;
  final String? message;
}

/// Parses Vietnam CCCD (gắn chip / Thẻ Căn cước 2024) and VNeID electronic card QR codes.
/// Supports standard 7-field format:
/// `CCCD_12_DIGITS|OLD_CMND|FULL_NAME|DDMMYYYY|GENDER|ADDRESS|ISSUE_DDMMYYYY`
/// as well as BOM/invisible-char prefixed payloads, 6-field variants without
/// the old CMND column, and 5-field variants without issue date.
class CccdQrParser {
  // Legacy CMND uses 9 digits, while CCCD uses 12 digits.
  static final RegExp _cccd12Regex = RegExp(r'^\d{9}(?:\d{3})?$');
  static final RegExp _digitsOnlyRegex = RegExp(r'^\d{8,12}$');
  static final RegExp _date8Regex = RegExp(r'^\d{8}$');

  /// Attempts to upgrade a generic [DocumentType.barcode] record into a
  /// structured CCCD/Passport record (or a [ScanStatus.failed] record if the
  /// payload is a corrupted identity QR). Returns `changed: false` if the
  /// record should remain as-is.
  static ({ScanRecord record, bool changed}) recoverRecord(ScanRecord r) {
    if (r.documentType != DocumentType.barcode || r.isFailed) {
      return (record: r, changed: false);
    }
    final raw = r.rawData.trim().isNotEmpty ? r.rawData : r.documentNumber;
    final parsed = parse(raw, scannedAt: r.scannedAt);
    if (parsed.status == CccdQrStatus.success && parsed.record != null) {
      final rec = parsed.record!;
      return (
        record: r.copyWith(
          documentType: rec.documentType,
          documentNumber: rec.documentNumber,
          oldIdNumber: rec.oldIdNumber,
          fullName: rec.fullName,
          dateOfBirth: rec.dateOfBirth,
          gender: rec.gender,
          nationality: rec.nationality,
          issuingCountry: rec.issuingCountry,
          address: rec.address,
          issueDate: rec.issueDate,
          expiryDate: rec.expiryDate,
        ),
        changed: true,
      );
    }
    if (parsed.status == CccdQrStatus.malformedDocumentQr &&
        parsed.record != null) {
      final rec = parsed.record!;
      return (
        record: r.copyWith(
          documentType: rec.documentType,
          documentNumber: rec.documentNumber,
          fullName: rec.fullName,
          dateOfBirth: '',
          gender: '',
          nationality: '',
          scanStatus: ScanStatus.failed,
          statusMessage: parsed.message ?? rec.statusMessage,
        ),
        changed: true,
      );
    }
    return (record: r, changed: false);
  }

  static CccdQrParseResult parse(String rawValue, {DateTime? scannedAt}) {
    final cleaned = normalizeNativeQr(rawValue) ?? _sanitizeRaw(rawValue);
    if (cleaned.isEmpty) {
      return const CccdQrParseResult(status: CccdQrStatus.invalid);
    }

    if (cleaned.contains('|')) {
      final parts = cleaned
          .split('|')
          .map((e) => e.replaceAll(RegExp(r'\s+'), ' ').trim())
          .toList();

      if (parts.length >= 4) {
        final firstUpper = parts[0].toUpperCase();

        // 1. Passport QR with explicit prefix:
        // `HC|P01234567|PHẠM THỊ LAN|14091988|Nữ|VNM|14092033|048188009876`
        if (_isPassportPrefix(firstUpper) && parts.length >= 5) {
          final passportRecord = _parsePassportPipeParts(
            parts: parts.sublist(1),
            rawData: cleaned,
            scannedAt: scannedAt,
          );
          if (passportRecord != null) {
            return CccdQrParseResult(
              status: CccdQrStatus.success,
              record: passportRecord,
            );
          }
        }

        // 2. CCCD / VNeID QR with optional prefix:
        // `CCCD|048198004411|...` or standard `048198004411|...`
        final cccdParts = _isCccdPrefix(firstUpper) && parts.length >= 5
            ? parts.sublist(1)
            : parts;
        final cccdDigits = cccdParts[0].replaceAll(RegExp(r'\D'), '');
        if (_cccd12Regex.hasMatch(cccdDigits)) {
          final parsedRecord = _parsePipeParts(
            cccd: cccdDigits,
            parts: cccdParts,
            rawData: cleaned,
            scannedAt: scannedAt,
          );
          if (parsedRecord != null) {
            return CccdQrParseResult(
              status: CccdQrStatus.success,
              record: parsedRecord,
            );
          }
        }

        // 3. Passport QR without prefix:
        // `P01234567|PHẠM THỊ LAN|14091988|Nữ|VNM|14092033|048188009876`
        if (_looksLikePassportNumber(parts[0])) {
          final passportRecord = _parsePassportPipeParts(
            parts: parts,
            rawData: cleaned,
            scannedAt: scannedAt,
          );
          if (passportRecord != null) {
            return CccdQrParseResult(
              status: CccdQrStatus.success,
              record: passportRecord,
            );
          }
        }

        // 4. Detect malformed CCCD / Passport pipe QR (e.g. invalid ID digits or
        // invalid DOB like `079095ABC||Ngô Bảo Châu|99992099|Khác|...|00000000`)
        // so it is logged as FAILED instead of falling back to generic QR Code.
        final malformed = _detectMalformedDocumentQr(
          parts: parts,
          rawData: cleaned,
          scannedAt: scannedAt,
        );
        if (malformed != null) return malformed;
      }
    }

    // 4. ICAO MRZ encoded inside a QR code (TD3 Passport 2-line or TD1 CCCD 3-line)
    final mrzQrRecord = _tryParseMrzQr(cleaned, scannedAt: scannedAt);
    if (mrzQrRecord != null) {
      return CccdQrParseResult(
        status: CccdQrStatus.success,
        record: mrzQrRecord,
      );
    }

    // 5. JSON identity QR (e.g. structured passport / CCCD JSON payload)
    final jsonQrRecord = _tryParseJsonIdentityQr(cleaned, scannedAt: scannedAt);
    if (jsonQrRecord != null) {
      return CccdQrParseResult(
        status: CccdQrStatus.success,
        record: jsonQrRecord,
      );
    }

    if (isLikelyVneidDynamicQr(cleaned)) {
      return const CccdQrParseResult(
        status: CccdQrStatus.vneidEncryptedQr,
        message:
            'Đây là mã QR động trang chủ VNeID (đã mã hóa). Hãy mở mục "Thẻ Căn cước" trên VNeID để quét trực tiếp!',
      );
    }

    return const CccdQrParseResult(status: CccdQrStatus.invalid);
  }

  static String _sanitizeRaw(String raw) {
    return raw
        .replaceAll(RegExp(r'[\uFEFF\u200B-\u200D\x00]'), '')
        .replaceAll('｜', '|')
        .replaceAll('¦', '|')
        .trim();
  }

  static ScanRecord? _parsePipeParts({
    required String cccd,
    required List<String> parts,
    required String rawData,
    DateTime? scannedAt,
  }) {
    // Variant A (compact without old CMND column):
    // `CCCD|FULL_NAME|DOB|GENDER|ADDRESS[|ISSUE_DATE]`
    final compactNoOldId =
        parts.length >= 4 &&
        parts[1].isNotEmpty &&
        !_digitsOnlyRegex.hasMatch(parts[1]) &&
        _looksLikePersonName(parts[1]) &&
        _looksLikeDate(parts[2]);

    if (compactNoOldId) {
      final fullName = parts[1];
      final dob = _formatDateFlexible(parts[2]);
      final gender = parts.length >= 4 ? _normalizeGender(parts[3]) : '';
      final address = parts.length >= 5 ? parts[4] : '';
      final issueDate = parts.length >= 6 ? _formatDateFlexible(parts[5]) : '';
      final expiryDate = parts.length >= 7 && _looksLikeDate(parts[6])
          ? _formatDateFlexible(parts[6])
          : '';

      return ScanRecord(
        documentType: DocumentType.cccd,
        scanSource: ScanSource.cccdQr,
        documentNumber: cccd,
        oldIdNumber: '',
        fullName: fullName,
        dateOfBirth: dob,
        gender: gender,
        nationality: 'Việt Nam',
        issuingCountry: 'VNM',
        address: address,
        issueDate: issueDate,
        expiryDate: expiryDate,
        rawData: rawData,
        scannedAt: scannedAt ?? DateTime.now(),
      );
    }

    // Variant B (standard Vietnam CCCD / Thẻ Căn cước 2024):
    // `CCCD|OLD_CMND|FULL_NAME|DOB|GENDER|ADDRESS[|ISSUE_DATE[|EXPIRY_DATE]]`
    if (parts.length >= 5) {
      final oldId = parts[1];
      final fullName = parts[2];
      if (parts[3].isNotEmpty && !_looksLikeDate(parts[3])) return null;
      final dob = _formatDateFlexible(parts[3]);
      final gender = _normalizeGender(parts[4]);
      final address = parts.length >= 6 ? parts[5] : '';
      final issueDate = parts.length >= 7 && _looksLikeDate(parts[6])
          ? _formatDateFlexible(parts[6])
          : '';
      final expiryDate = parts.length >= 8 && _looksLikeDate(parts[7])
          ? _formatDateFlexible(parts[7])
          : '';

      if (fullName.isEmpty) return null;

      return ScanRecord(
        documentType: DocumentType.cccd,
        scanSource: ScanSource.cccdQr,
        documentNumber: cccd,
        oldIdNumber: oldId,
        fullName: fullName,
        dateOfBirth: dob,
        gender: gender,
        nationality: 'Việt Nam',
        issuingCountry: 'VNM',
        address: address,
        issueDate: issueDate,
        expiryDate: expiryDate,
        rawData: rawData,
        scannedAt: scannedAt ?? DateTime.now(),
      );
    }

    return null;
  }

  static CccdQrParseResult? _detectMalformedDocumentQr({
    required List<String> parts,
    required String rawData,
    DateTime? scannedAt,
  }) {
    if (parts.length < 4 || parts.length > 9) return null;
    final firstUpper = parts[0].toUpperCase();
    final hasPassportPrefix = _isPassportPrefix(firstUpper);
    final hasCccdPrefix = _isCccdPrefix(firstUpper);

    final effective = (hasPassportPrefix || hasCccdPrefix)
        ? parts.sublist(1)
        : parts;
    if (effective.length < 4) return null;

    final rawId = effective[0].trim();
    final nameAt1 = _looksLikePersonName(effective[1]);
    final nameAt2 = effective.length >= 3 && _looksLikePersonName(effective[2]);

    final hasGenderToken = effective.any((p) {
      final l = p.trim().toLowerCase();
      return l == 'nam' ||
          l == 'nữ' ||
          l == 'nu' ||
          l == 'khác' ||
          l == 'khac' ||
          l == 'male' ||
          l == 'female';
    });
    final has8DigitSlot = effective
        .skip(1)
        .any((p) => RegExp(r'^\d{8}$').hasMatch(p.trim()));
    final looksLikeAttemptedId =
        RegExp(r'^[A-Za-z0-9]{6,15}$').hasMatch(rawId) &&
        RegExp(r'\d').allMatches(rawId).length >= 4;

    final clearlyIdentityQr =
        hasPassportPrefix ||
        hasCccdPrefix ||
        (effective.length >= 5 &&
            looksLikeAttemptedId &&
            (nameAt1 || nameAt2) &&
            (hasGenderToken || has8DigitSlot));

    if (!clearlyIdentityQr) return null;

    final docType = hasPassportPrefix
        ? DocumentType.passport
        : DocumentType.cccd;
    final parsedName = nameAt2
        ? effective[2].trim()
        : (nameAt1 ? effective[1].trim() : '');
    final dobCandidate = nameAt2
        ? (effective.length > 3 ? effective[3].trim() : '')
        : (effective.length > 2 ? effective[2].trim() : '');

    final issues = <String>[];
    if (docType == DocumentType.cccd && !_cccd12Regex.hasMatch(rawId)) {
      issues.add('Số CCCD sai định dạng ($rawId)');
    } else if (docType == DocumentType.passport &&
        !RegExp(r'^[A-Za-z0-9]{6,12}$').hasMatch(rawId)) {
      issues.add('Số hộ chiếu sai định dạng ($rawId)');
    }
    if (dobCandidate.isNotEmpty && !_looksLikeDate(dobCandidate)) {
      issues.add('Ngày sinh không hợp lệ ($dobCandidate)');
    }
    if (parsedName.isEmpty) {
      issues.add('Thiếu họ tên');
    }

    final detailMsg = issues.isNotEmpty
        ? 'Mã QR giấy tờ không hợp lệ: ${issues.join(' • ')}'
        : 'Mã QR giấy tờ sai định dạng hoặc bị lỗi dữ liệu.';

    return CccdQrParseResult(
      status: CccdQrStatus.malformedDocumentQr,
      message: detailMsg,
      record: ScanRecord(
        documentType: docType,
        scanSource: ScanSource.cccdQr,
        documentNumber: rawId,
        fullName: parsedName.isNotEmpty ? parsedName : 'Mã QR giấy tờ bị lỗi',
        scanStatus: ScanStatus.failed,
        statusMessage: detailMsg,
        rawData: rawData,
        scannedAt: scannedAt ?? DateTime.now(),
      ),
    );
  }

  static bool _isPassportPrefix(String upper) {
    return upper == 'HC' ||
        upper == 'PP' ||
        upper == 'PASSPORT' ||
        upper == 'HỘ CHIẾU' ||
        upper == 'HO CHIEU';
  }

  static bool _isCccdPrefix(String upper) {
    return upper == 'CCCD' ||
        upper == 'VNEID' ||
        upper == 'CMND' ||
        upper == 'ID';
  }

  static bool _looksLikePassportNumber(String value) {
    final cleaned = value.trim().toUpperCase();
    return RegExp(r'^[A-Z]{1,2}\d{6,9}$').hasMatch(cleaned);
  }

  /// Parses pipe-delimited Passport QR payloads (after stripping optional `HC|` prefix):
  /// `PASSPORT_NO|FULL_NAME|DOB|GENDER[|NATIONALITY[|EXPIRY_DATE[|PERSONAL_ID]]]`
  static ScanRecord? _parsePassportPipeParts({
    required List<String> parts,
    required String rawData,
    DateTime? scannedAt,
  }) {
    if (parts.length < 4) return null;
    final passportNumber = parts[0].toUpperCase().replaceAll(
      RegExp(r'\s+'),
      '',
    );
    if (!RegExp(r'^[A-Z0-9]{6,12}$').hasMatch(passportNumber) ||
        !RegExp(r'\d').hasMatch(passportNumber)) {
      return null;
    }

    final fullName = parts[1].trim();
    if (fullName.isEmpty || !_looksLikePersonName(fullName)) return null;

    final dobRaw = parts[2].trim();
    if (!_looksLikeDate(dobRaw)) return null;
    final dob = _formatDateFlexible(dobRaw);

    final gender = _normalizeGender(parts[3]);
    String nationalityRaw = parts.length >= 5 ? parts[4].trim() : '';
    String issuingCountry = '';
    String nationality = '';
    if (nationalityRaw.isNotEmpty) {
      final upperNat = nationalityRaw.toUpperCase();
      if (RegExp(r'^[A-Z]{3}$').hasMatch(upperNat)) {
        issuingCountry = upperNat;
      }
      nationality = MrzParser.countryName(nationalityRaw);
    }

    String expiryDate = '';
    String issueDate = '';
    String oldIdNumber = '';
    for (int i = 5; i < parts.length; i++) {
      final token = parts[i].trim();
      if (token.isEmpty) continue;
      if (_looksLikeDate(token)) {
        final formatted = _formatDateFlexible(token);
        if (expiryDate.isEmpty) {
          expiryDate = formatted;
        } else if (issueDate.isEmpty) {
          issueDate = formatted;
        }
      } else if (oldIdNumber.isEmpty && _digitsOnlyRegex.hasMatch(token)) {
        oldIdNumber = token;
      }
    }

    return ScanRecord(
      documentType: DocumentType.passport,
      scanSource: ScanSource.cccdQr,
      documentNumber: passportNumber,
      oldIdNumber: oldIdNumber,
      fullName: fullName,
      dateOfBirth: dob,
      gender: gender,
      nationality: nationality,
      issuingCountry: issuingCountry,
      issueDate: issueDate,
      expiryDate: expiryDate,
      rawData: rawData,
      scannedAt: scannedAt ?? DateTime.now(),
    );
  }

  static ScanRecord? _tryParseMrzQr(String raw, {DateTime? scannedAt}) {
    if (!raw.contains('<<')) return null;

    // Try strict ICAO check-digit parser first.
    final strict = MrzParser.parseFromOcrText(
      raw,
      allowPassport: true,
      allowIdCard: true,
      scannedAt: scannedAt,
    );
    if (strict != null) {
      return strict.copyWith(scanSource: ScanSource.cccdQr, rawData: raw);
    }

    // Fallback for digital QR payloads containing MRZ lines whose check digits
    // may be synthetic (QR decoding is exact, unlike noisy camera OCR).
    var lines = raw
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim().replaceAll(' ', '').toUpperCase())
        .where((l) => l.isNotEmpty)
        .toList();

    // Handle single-line concatenated TD3 MRZ (88 chars)
    if (lines.length == 1 &&
        lines[0].length >= 80 &&
        lines[0].length <= 92 &&
        lines[0].startsWith('P')) {
      lines = [lines[0].substring(0, 44), lines[0].substring(44)];
    }

    // TD3 Passport MRZ (2 lines x 44 chars)
    if (lines.length >= 2 &&
        lines[0].startsWith('P') &&
        lines[0].length >= 20 &&
        lines[1].length >= 28) {
      final l1 = lines[0];
      final l2 = lines[1].padRight(44, '<');

      final issuingCountry = l1.substring(2, 5).replaceAll('<', '');
      final fullName = _parseMrzName(l1.substring(5));
      final docNumber = l2.substring(0, 9).replaceAll('<', '');
      final natCode = l2.substring(10, 13).replaceAll('<', '');
      final dob = _formatMrzYyMmDd(l2.substring(13, 19), isExpiry: false);
      final sexChar = l2[20];
      final expiry = _formatMrzYyMmDd(l2.substring(21, 27), isExpiry: true);
      final personalId = l2.substring(28, 42).replaceAll('<', '');

      if (docNumber.length >= 5 && fullName.isNotEmpty && dob.isNotEmpty) {
        final gender = sexChar == 'M' ? 'Nam' : (sexChar == 'F' ? 'Nữ' : '');
        final resolvedNat = natCode.isNotEmpty
            ? MrzParser.countryName(natCode)
            : MrzParser.countryName(issuingCountry);
        return ScanRecord(
          documentType: DocumentType.passport,
          scanSource: ScanSource.cccdQr,
          documentNumber: docNumber,
          oldIdNumber: personalId,
          fullName: fullName,
          dateOfBirth: dob,
          gender: gender,
          nationality: resolvedNat,
          issuingCountry: issuingCountry,
          expiryDate: expiry,
          rawData: raw,
          scannedAt: scannedAt ?? DateTime.now(),
        );
      }
    }

    // TD1 ID Card / CCCD MRZ (3 lines x 30 chars)
    if (lines.length >= 3 &&
        (lines[0].startsWith('I') ||
            lines[0].startsWith('A') ||
            lines[0].startsWith('C')) &&
        lines[0].length >= 15 &&
        lines[1].length >= 18 &&
        lines[2].contains('<<')) {
      final l1 = lines[0].padRight(30, '<');
      final l2 = lines[1].padRight(30, '<');
      final l3 = lines[2];

      final issuingCountry = l1.substring(2, 5).replaceAll('<', '');
      final doc9 = l1.substring(5, 14).replaceAll('<', '');
      final opt1 = l1.substring(15, 30).replaceAll('<', '');
      final cccd12Match = RegExp(r'\d{12}').firstMatch(opt1);
      final docNumber = (issuingCountry == 'VNM' && cccd12Match != null)
          ? cccd12Match.group(0)!
          : doc9;

      final dob = _formatMrzYyMmDd(l2.substring(0, 6), isExpiry: false);
      final sexChar = l2[7];
      final expiry = _formatMrzYyMmDd(l2.substring(8, 14), isExpiry: true);
      final natCode = l2.substring(15, 18).replaceAll('<', '');
      final fullName = _parseMrzName(l3);

      if (docNumber.length >= 6 && fullName.isNotEmpty && dob.isNotEmpty) {
        final gender = sexChar == 'M' ? 'Nam' : (sexChar == 'F' ? 'Nữ' : '');
        final resolvedNat = natCode.isNotEmpty
            ? MrzParser.countryName(natCode)
            : MrzParser.countryName(issuingCountry);
        return ScanRecord(
          documentType: DocumentType.cccd,
          scanSource: ScanSource.cccdQr,
          documentNumber: docNumber,
          fullName: fullName,
          dateOfBirth: dob,
          gender: gender,
          nationality: resolvedNat,
          issuingCountry: issuingCountry,
          expiryDate: expiry,
          rawData: raw,
          scannedAt: scannedAt ?? DateTime.now(),
        );
      }
    }

    return null;
  }

  static String _parseMrzName(String rawNameSection) {
    final trimmed = rawNameSection.replaceAll(RegExp(r'<+$'), '');
    if (trimmed.isEmpty) return '';
    final segments = trimmed.split('<<');
    final parts = <String>[];
    for (final seg in segments) {
      final words = seg
          .split('<')
          .map((w) => w.trim())
          .where((w) => w.isNotEmpty);
      parts.addAll(words);
    }
    return parts.join(' ').trim();
  }

  static String _formatMrzYyMmDd(String yymmdd, {required bool isExpiry}) {
    if (!RegExp(r'^\d{6}$').hasMatch(yymmdd)) return '';
    final yy = int.parse(yymmdd.substring(0, 2));
    final mm = int.parse(yymmdd.substring(2, 4));
    final dd = int.parse(yymmdd.substring(4, 6));
    if (mm < 1 || mm > 12 || dd < 1 || dd > 31) return '';
    final currentYy = DateTime.now().year % 100;
    final yyyy = isExpiry
        ? (yy <= currentYy + 25 ? 2000 + yy : 1900 + yy)
        : (yy <= currentYy ? 2000 + yy : 1900 + yy);
    return '${dd.toString().padLeft(2, '0')}/${mm.toString().padLeft(2, '0')}/$yyyy';
  }

  static ScanRecord? _tryParseJsonIdentityQr(
    String raw, {
    DateTime? scannedAt,
  }) {
    if (!raw.startsWith('{') || !raw.endsWith('}')) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;

      final normalized = <String, String>{};
      for (final entry in decoded.entries) {
        final k = entry.key.toString().trim().toLowerCase().replaceAll(
          RegExp(r'[\s_\-.]+'),
          '',
        );
        final v = entry.value?.toString().trim() ?? '';
        if (k.isNotEmpty && v.isNotEmpty) {
          normalized[k] = v;
        }
      }

      String pick(List<String> keys) {
        for (final k in keys) {
          final v = normalized[k];
          if (v != null && v.isNotEmpty) return v;
        }
        return '';
      }

      final fullName = pick([
        'fullname',
        'name',
        'hoten',
        'hovaten',
        'displayname',
        'tenkhach',
        'guestname',
      ]);
      final passportVal = pick([
        'passport',
        'passportnumber',
        'sohochieu',
        'hc',
      ]);
      final cccdVal = pick([
        'cccd',
        'socccd',
        'cmnd',
        'idnumber',
        'identitynumber',
        'documentnumber',
        'sogiayto',
      ]);
      final docNumber = passportVal.isNotEmpty ? passportVal : cccdVal;
      if (fullName.isEmpty || docNumber.isEmpty) return null;

      final typeHint = pick(['type', 'documenttype', 'loai']).toLowerCase();
      final isPassport =
          passportVal.isNotEmpty ||
          typeHint.contains('passport') ||
          typeHint.contains('hochieu') ||
          typeHint.contains('hộ chiếu') ||
          typeHint == 'hc' ||
          _looksLikePassportNumber(docNumber);

      final dob = _formatDateFlexible(
        pick(['dob', 'dateofbirth', 'ngaysinh', 'birthday']),
      );
      final gender = _normalizeGender(pick(['gender', 'sex', 'gioitinh']));
      final natRaw = pick(['nationality', 'quoctich', 'country']);
      final nationality = natRaw.isNotEmpty
          ? MrzParser.countryName(natRaw)
          : (isPassport ? '' : 'Việt Nam');

      return ScanRecord(
        documentType: isPassport ? DocumentType.passport : DocumentType.cccd,
        scanSource: ScanSource.cccdQr,
        documentNumber: docNumber.toUpperCase(),
        fullName: fullName,
        dateOfBirth: dob,
        gender: gender,
        nationality: nationality,
        address: pick(['address', 'diachi', 'noithuongtru']),
        issueDate: _formatDateFlexible(pick(['issuedate', 'ngaycap'])),
        expiryDate: _formatDateFlexible(pick(['expirydate', 'ngayhethan'])),
        rawData: raw,
        scannedAt: scannedAt ?? DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }

  static bool _looksLikePersonName(String value) {
    final trimmed = value.trim();
    if (trimmed.length < 3 || RegExp(r'\d').hasMatch(trimmed)) return false;
    return trimmed.contains(' ');
  }

  static bool _looksLikeDate(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return false;
    if (RegExp(r'^\d{4}[/\-.]\d{1,2}[/\-.]\d{1,2}$').hasMatch(trimmed)) {
      return true;
    }
    if (RegExp(r'^\d{1,2}[/\-.]\d{1,2}[/\-.]\d{4}$').hasMatch(trimmed)) {
      return true;
    }
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (!_date8Regex.hasMatch(digits)) return false;
    final dd = int.tryParse(digits.substring(0, 2)) ?? 0;
    final mm = int.tryParse(digits.substring(2, 4)) ?? 0;
    final yyyy = int.tryParse(digits.substring(4, 8)) ?? 0;
    if (dd >= 1 &&
        dd <= 31 &&
        mm >= 1 &&
        mm <= 12 &&
        yyyy >= 1900 &&
        yyyy <= 2100) {
      return true;
    }
    final y4 = int.tryParse(digits.substring(0, 4)) ?? 0;
    final m2 = int.tryParse(digits.substring(4, 6)) ?? 0;
    final d2 = int.tryParse(digits.substring(6, 8)) ?? 0;
    return y4 >= 1900 &&
        y4 <= 2100 &&
        m2 >= 1 &&
        m2 <= 12 &&
        d2 >= 1 &&
        d2 <= 31;
  }

  /// Detects VNeID home-screen dynamic QR payloads (encrypted/tokenized/vneid links).
  static bool isLikelyVneidDynamicQr(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('vneid') ||
        lower.contains('dancuquocgia') ||
        lower.contains('bocongan')) {
      return true;
    }
    // JWT or long base64/hex encrypted token typically shown on VNeID dynamic QR
    if (raw.startsWith('eyJ') && raw.split('.').length == 3) {
      return true;
    }
    final isLongToken =
        raw.length >= 64 &&
        !raw.contains(' ') &&
        !raw.contains('|') &&
        !lower.startsWith('http');
    if (isLongToken && RegExp(r'^[A-Za-z0-9+/=_\-.:]+$').hasMatch(raw)) {
      return true;
    }
    return false;
  }

  static String _formatDateFlexible(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return '';

    final ymdMatch = RegExp(
      r'^(\d{4})[/\-.](\d{1,2})[/\-.](\d{1,2})$',
    ).firstMatch(trimmed);
    if (ymdMatch != null) {
      final yyyy = ymdMatch.group(1)!;
      final mm = ymdMatch.group(2)!.padLeft(2, '0');
      final dd = ymdMatch.group(3)!.padLeft(2, '0');
      return '$dd/$mm/$yyyy';
    }

    final dmyMatch = RegExp(
      r'^(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{4})$',
    ).firstMatch(trimmed);
    if (dmyMatch != null) {
      final dd = dmyMatch.group(1)!.padLeft(2, '0');
      final mm = dmyMatch.group(2)!.padLeft(2, '0');
      final yyyy = dmyMatch.group(3)!;
      return '$dd/$mm/$yyyy';
    }

    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (!_date8Regex.hasMatch(digits)) return trimmed;

    final first4 = int.tryParse(digits.substring(0, 4)) ?? 0;
    final first2 = int.tryParse(digits.substring(0, 2)) ?? 0;
    final mid2 = int.tryParse(digits.substring(2, 4)) ?? 0;
    final last4 = int.tryParse(digits.substring(4, 8)) ?? 0;

    // Prefer DDMMYYYY (standard Vietnam CCCD format) when valid.
    if (first2 >= 1 &&
        first2 <= 31 &&
        mid2 >= 1 &&
        mid2 <= 12 &&
        last4 >= 1900 &&
        last4 <= 2100) {
      return '${digits.substring(0, 2)}/${digits.substring(2, 4)}/${digits.substring(4, 8)}';
    }

    // Fallback for YYYYMMDD.
    if (first4 >= 1900 && first4 <= 2100) {
      final mm = digits.substring(4, 6);
      final dd = digits.substring(6, 8);
      return '$dd/$mm/$first4';
    }

    return trimmed;
  }

  static String _normalizeGender(String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower == 'nam' || lower == 'm' || lower == 'male') return 'Nam';
    if (lower == 'nữ' || lower == 'nu' || lower == 'f' || lower == 'female') {
      return 'Nữ';
    }
    return raw.trim();
  }
}
