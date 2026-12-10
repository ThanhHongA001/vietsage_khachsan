import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietsage_khachsan/scan/api/model/scan_record.dart';
import 'package:vietsage_khachsan/scan/ui/views/history_record_item_view.dart';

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
      final dobGenderFinder =
          find.textContaining('Ngày sinh: 15/05/1990', findRichText: true);
      final genderFinder =
          find.textContaining('Giới tính: Nam', findRichText: true);
      final nationalityFinder = find.text('Việt Nam');

      expect(typeFinder, findsOneWidget);
      expect(statusFinder, findsOneWidget);
      expect(nameFinder, findsOneWidget);
      expect(codeFinder, findsOneWidget);
      expect(dobGenderFinder, findsOneWidget);
      expect(genderFinder, findsOneWidget);
      expect(nationalityFinder, findsOneWidget);

      final typeRect = tester.getRect(typeFinder);
      final statusRect = tester.getRect(statusFinder);
      final nameRect = tester.getRect(nameFinder);
      final codeRect = tester.getRect(codeFinder);
      final dobRect = tester.getRect(dobGenderFinder);
      final genderRect = tester.getRect(genderFinder);
      final nationalityRect = tester.getRect(nationalityFinder);

      // Type (left) and Status (right) on the exact same horizontal row
      expect((typeRect.center.dy - statusRect.center.dy).abs(), lessThan(4));
      expect(typeRect.right, lessThan(statusRect.left));

      // Vertical order: header -> name -> code -> dob + gender -> nationality
      expect(nameRect.top, greaterThan(typeRect.bottom));
      expect(codeRect.top, greaterThan(nameRect.bottom));
      expect(dobRect.top, greaterThan(codeRect.bottom));
      expect((dobRect.center.dy - genderRect.center.dy).abs(), lessThan(4));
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
}
