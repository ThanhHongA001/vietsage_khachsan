import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vietsage_khachsan/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Unified login screen renders cleanly and validates empty form', (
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
    expect(find.text('Đăng nhập'), findsOneWidget);
    expect(find.text('Tự động'), findsNothing);
    expect(find.text('Scan'), findsNothing);
    expect(find.text('Buồng phòng'), findsNothing);

    // Validate empty form submission
    await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.pump();

    expect(find.text('Vui lòng nhập email'), findsOneWidget);
    expect(find.text('Vui lòng nhập mật khẩu'), findsOneWidget);
  });
}
