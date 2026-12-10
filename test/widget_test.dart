import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vietsage_khachsan/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Unified login screen renders and validates empty form', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const VietSageKhachSanApp(
        enableAutoUpdate: false,
        bootstrapOnStart: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('VietSage Hotel'), findsOneWidget);
    expect(find.text('Tự động'), findsOneWidget);
    expect(find.text('Scan'), findsOneWidget);
    expect(find.text('Buồng phòng'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsOneWidget);

    // Switch login mode segments cleanly
    await tester.tap(find.text('Scan'));
    await tester.pump();
    await tester.tap(find.text('Buồng phòng'));
    await tester.pump();
    await tester.tap(find.text('Tự động'));
    await tester.pump();

    // Validate empty form submission
    await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.pump();

    expect(find.text('Vui lòng nhập email'), findsOneWidget);
    expect(find.text('Vui lòng nhập mật khẩu'), findsOneWidget);
  });
}
