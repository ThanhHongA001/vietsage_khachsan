import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietsage_khachsan/scan/api/model/scan_record.dart';
import 'package:vietsage_khachsan/scan/api/parsers/cccd_qr_parser.dart';
import 'package:vietsage_khachsan/scan/api/parsers/qr_detail_parser.dart';
import 'package:vietsage_khachsan/scan/ui/views/history_record_item_view.dart';
import 'package:vietsage_khachsan/scan/ui/views/scanner_overlay_view.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 360,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: child,
          ),
        ),
      ),
    );
  }

  testWidgets(
    'renders type on left, status on right on same row, and fixed 4-line field order',
    (WidgetTester tester) async {
      final record = ScanRecord(
        documentType: DocumentType.cccd,
        scanSource: ScanSource.cccdQr,
        documentNumber: '001090012345',
        fullName: 'NGUYEN VAN A',
        dateOfBirth: '15/05/1990',
        gender: 'Nam',
        nationality: 'Việt Nam',
        scanStatus: ScanStatus.success,
        scannedAt: DateTime(2026, 12, 10, 17, 30),
      );

      await tester.pumpWidget(
        wrap(
          HistoryRecordItemView(
            record: record,
            formattedTimestamp: '17:30 • 10/12/2026',
            onTap: () {},
            onCopy: () {},
            onDelete: () {},
          ),
        ),
      );

      final typeFinder = find.text('CCCD / VNeID');
      final statusFinder = find.text('Thành công');
      final nameFinder = find.text('NGUYEN VAN A');
      final codeFinder = find.text('001090012345');
      final dobGenderFinder = find.textContaining(
        'Ngày sinh: 15/05/1990 • Giới tính: Nam',
        findRichText: true,
      );
      final nationalityFinder = find.text('Việt Nam');

      expect(typeFinder, findsOneWidget);
      expect(statusFinder, findsOneWidget);
      expect(nameFinder, findsOneWidget);
      expect(codeFinder, findsOneWidget);
      expect(dobGenderFinder, findsOneWidget);
      expect(nationalityFinder, findsOneWidget);

      final typeRect = tester.getRect(typeFinder);
      final statusRect = tester.getRect(statusFinder);
      final nameRect = tester.getRect(nameFinder);
      final codeRect = tester.getRect(codeFinder);
      final dobRect = tester.getRect(dobGenderFinder);
      final nationalityRect = tester.getRect(nationalityFinder);

      // Type (left) and Status (right) on the exact same horizontal row
      expect((typeRect.center.dy - statusRect.center.dy).abs(), lessThan(4));
      expect(typeRect.right, lessThan(statusRect.left));

      // Vertical order: header -> name -> code -> dob + gender -> nationality
      expect(nameRect.top, greaterThan(typeRect.bottom));
      expect(codeRect.top, greaterThan(nameRect.bottom));
      expect(dobRect.top, greaterThan(codeRect.bottom));
      expect(nationalityRect.top, greaterThan(dobRect.bottom));
    },
  );

  testWidgets(
    'keeps identical card height across CCCD, Passport duplicate, Barcode, and Failed items',
    (WidgetTester tester) async {
      final records = [
        ScanRecord(
          documentType: DocumentType.cccd,
          scanSource: ScanSource.cccdQr,
          documentNumber: '001090012345',
          fullName: 'NGUYEN VAN A',
          dateOfBirth: '15/05/1990',
          gender: 'Nam',
          nationality: 'Việt Nam',
          scanStatus: ScanStatus.success,
          scannedAt: DateTime(2026, 12, 10, 17, 30),
        ),
        ScanRecord(
          documentType: DocumentType.passport,
          scanSource: ScanSource.passportMrz,
          documentNumber: 'M83813344',
          fullName: 'KIM MINJUN',
          dateOfBirth: '13/11/1984',
          gender: 'Nam',
          nationality: 'Hàn Quốc',
          scanStatus: ScanStatus.duplicate,
          statusMessage: 'Đã quét trùng trong ngày',
          scannedAt: DateTime(2026, 12, 10, 17, 28),
        ),
        ScanRecord(
          documentType: DocumentType.barcode,
          scanSource: ScanSource.barcode,
          documentNumber: '8934567890123',
          fullName: 'QR Code',
          scanStatus: ScanStatus.success,
          scannedAt: DateTime(2026, 12, 10, 17, 25),
        ),
        ScanRecord(
          documentType: DocumentType.cccd,
          scanSource: ScanSource.gallery,
          documentNumber: '',
          fullName: 'Không đọc được giấy tờ',
          scanStatus: ScanStatus.failed,
          statusMessage: 'Không tìm thấy mã trong ảnh',
          scannedAt: DateTime(2026, 12, 10, 17, 20),
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: SizedBox(
                width: 360,
                child: Column(
                  children: records
                      .map(
                        (r) => HistoryRecordItemView(
                          record: r,
                          formattedTimestamp: '17:30 • 10/12/2026',
                          onTap: () {},
                          onCopy: () {},
                          onDelete: () {},
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
          ),
        ),
      );

      final cards = tester.widgetList<Card>(find.byType(Card)).toList();
      expect(cards.length, 4);

      final heights = List.generate(
        4,
        (i) => tester.getSize(find.byType(Card).at(i)).height,
      );
      for (final h in heights) {
        expect((h - heights.first).abs(), lessThan(1.0));
      }

      expect(find.text('Hộ chiếu'), findsOneWidget);
      expect(find.text('Trùng'), findsOneWidget);
      expect(find.text('Mã vạch / QR'), findsOneWidget);
      expect(find.text('Thất bại'), findsOneWidget);
    },
  );

  test('CccdQrParser parses HC| passport QR and CCCD| prefixed QR', () {
    final hcResult = CccdQrParser.parse(
      'HC|P01234567|PHẠM THỊ LAN|14091988|Nữ|VNM|14092033|048188009876',
    );
    expect(hcResult.status, CccdQrStatus.success);
    final hc = hcResult.record!;
    expect(hc.documentType, DocumentType.passport);
    expect(hc.documentNumber, 'P01234567');
    expect(hc.fullName, 'PHẠM THỊ LAN');
    expect(hc.dateOfBirth, '14/09/1988');
    expect(hc.gender, 'Nữ');
    expect(hc.nationality, 'Việt Nam');
    expect(hc.issuingCountry, 'VNM');
    expect(hc.expiryDate, '14/09/2033');
    expect(hc.oldIdNumber, '048188009876');

    final cccdPrefixed = CccdQrParser.parse(
      'CCCD|048198004411||Võ Minh Khang|19071998|Nam|Đà Nẵng|10102021',
    );
    expect(cccdPrefixed.status, CccdQrStatus.success);
    expect(cccdPrefixed.record!.documentType, DocumentType.cccd);
    expect(cccdPrefixed.record!.documentNumber, '048198004411');
    expect(cccdPrefixed.record!.fullName, 'Võ Minh Khang');
    expect(cccdPrefixed.record!.dateOfBirth, '19/07/1998');
  });

  testWidgets(
    'HistoryRecordItemView recovers legacy barcode HC| passport record on display',
    (WidgetTester tester) async {
      final legacyRecord = ScanRecord(
        documentType: DocumentType.barcode,
        scanSource: ScanSource.barcode,
        documentNumber:
            'HC|P01234567|PHẠM THỊ LAN|14091988|Nữ|VNM|14092033|048188009876',
        fullName: 'QR Code',
        rawData:
            'HC|P01234567|PHẠM THỊ LAN|14091988|Nữ|VNM|14092033|048188009876',
        scanStatus: ScanStatus.success,
        scannedAt: DateTime(2026, 12, 10, 16, 51),
      );

      await tester.pumpWidget(
        wrap(
          HistoryRecordItemView(
            record: legacyRecord,
            formattedTimestamp: '16:51 • 10/12/2026',
            onTap: () {},
            onCopy: () {},
            onDelete: () {},
          ),
        ),
      );

      expect(find.text('Hộ chiếu'), findsOneWidget);
      expect(find.text('PHẠM THỊ LAN'), findsOneWidget);
      expect(find.text('P01234567'), findsOneWidget);
      expect(
        find.textContaining('Ngày sinh: 14/09/1988 • Giới tính: Nữ',
            findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Việt Nam'), findsOneWidget);
      expect(find.text('QR Code'), findsNothing);
    },
  );

  testWidgets(
    'CccdQrParser and HistoryRecordItemView recover TD3 MRZ encoded inside QR code',
    (WidgetTester tester) async {
      const mrzQr =
          'P<VNMTRAN<<QUANG<DUNG<<<<<<<<<<<<<<<<<<<<<<<\n'
          'E987654321VNM8501204M3401202001085009911<<08';

      final parsed = CccdQrParser.parse(mrzQr);
      expect(parsed.status, CccdQrStatus.success);
      final rec = parsed.record!;
      expect(rec.documentType, DocumentType.passport);
      expect(rec.documentNumber, 'E98765432');
      expect(rec.fullName, 'TRAN QUANG DUNG');
      expect(rec.dateOfBirth, '20/01/1985');
      expect(rec.gender, 'Nam');
      expect(rec.nationality, 'Việt Nam');
      expect(rec.expiryDate, '20/01/2034');
      expect(rec.oldIdNumber, '001085009911');

      final legacyRecord = ScanRecord(
        documentType: DocumentType.barcode,
        scanSource: ScanSource.barcode,
        documentNumber: mrzQr,
        fullName: 'QR Code',
        rawData: mrzQr,
        scanStatus: ScanStatus.success,
        scannedAt: DateTime(2026, 12, 10, 16, 51),
      );

      await tester.pumpWidget(
        wrap(
          HistoryRecordItemView(
            record: legacyRecord,
            formattedTimestamp: '16:51 • 10/12/2026',
            onTap: () {},
            onCopy: () {},
            onDelete: () {},
          ),
        ),
      );

      expect(find.text('Hộ chiếu'), findsOneWidget);
      expect(find.text('TRAN QUANG DUNG'), findsOneWidget);
      expect(find.text('E98765432'), findsOneWidget);
      expect(
        find.textContaining(
          'Ngày sinh: 20/01/1985 • Giới tính: Nam',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(find.text('Việt Nam'), findsOneWidget);
      expect(find.text('QR Code'), findsNothing);
    },
  );

  test(
    'flags corrupted CCCD QR as malformedDocumentQr and removes Thông tin 1/2 labels',
    () {
      const badQr =
          '079095ABC||Ngô Bảo Châu|99992099|Khác|Địa chỉ lỗi|00000000';
      final result = CccdQrParser.parse(badQr);
      expect(result.status, CccdQrStatus.malformedDocumentQr);
      expect(result.record, isNotNull);
      expect(result.record!.documentType, DocumentType.cccd);
      expect(result.record!.scanStatus, ScanStatus.failed);
      expect(result.record!.fullName, 'Ngô Bảo Châu');
      expect(result.record!.documentNumber, '079095ABC');
      expect(result.message, contains('079095ABC'));
      expect(result.message, contains('99992099'));

      // Unlabeled pipe payload must NOT generate "Thông tin 1", "Thông tin 2"
      final qrDetail = QrDetailParser.parse('FOO|BAR|BAZ', formatLabel: 'QR Code');
      expect(qrDetail.isStructured, isFalse);
      expect(
        qrDetail.fields.any((f) => f.label.startsWith('Thông tin ')),
        isFalse,
      );
    },
  );

  testWidgets('ScannerOverlayView renders cleanly with RepaintBoundary', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ScannerOverlayView(
            laserAnimation: AlwaysStoppedAnimation<double>(0.5),
          ),
        ),
      ),
    );
    expect(find.byType(ScannerOverlayView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
