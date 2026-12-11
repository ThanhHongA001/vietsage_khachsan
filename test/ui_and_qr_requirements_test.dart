import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vietsage_khachsan/buongphong/api/model/room_model.dart';
import 'package:vietsage_khachsan/buongphong/api/model/setup_item_model.dart';
import 'package:vietsage_khachsan/buongphong/api/notification_helper.dart';
import 'package:vietsage_khachsan/buongphong/api/qr_room_matcher.dart';
import 'package:vietsage_khachsan/buongphong/ui/views/profile_logout_dialog_view.dart';
import 'package:vietsage_khachsan/buongphong/ui/views/profile_view.dart';
import 'package:vietsage_khachsan/buongphong/ui/views/task_detail_view.dart';
import 'package:vietsage_khachsan/buongphong/ui/views/theme/bp_strings.dart';
import 'package:vietsage_khachsan/core/auth/unified_auth_service.dart';
import 'package:vietsage_khachsan/core/auth/unified_login_logic.dart';
import 'package:vietsage_khachsan/scan/api/model/auth_session.dart';
import 'package:vietsage_khachsan/scan/ui/views/account_settings_sheet_view.dart';
import 'package:vietsage_khachsan/scan/ui/views/logout_confirm_dialog_view.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'unified_last_email_v1': 'olduser@hotel.vn',
      'last_email': 'oldbp@hotel.vn',
    });
  });

  group('Login & Logout input requirements', () {
    testWidgets(
      'Login account field has label "Tài Khoản", no hint text, and does not prefill last email',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: UnifiedLoginLogicPage(
              onLoginSuccess: (_) {},
              loadVersionOnInit: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tài Khoản'), findsOneWidget);
        expect(find.text('Email tài khoản'), findsNothing);
        expect(find.text('nhanvien@hotel.vn'), findsNothing);
        expect(find.text('olduser@hotel.vn'), findsNothing);

        final fields = tester
            .widgetList<TextFormField>(find.byType(TextFormField))
            .toList();
        expect(fields.length, 2);
        expect(fields[0].controller?.text, isEmpty);
        expect(fields[1].controller?.text, isEmpty);
      },
    );

    test('logoutAll clears persisted last email so inputs stay empty', () async {
      final auth = UnifiedAuthService();
      await auth.logoutAll();
      expect(await auth.getLastEmail(), isEmpty);
    });
  });

  group('Account / Logout sheet parity & hidden controls', () {
    testWidgets(
      'Scan AccountSettingsSheetView hides "Gửi cho quầy chung" by default',
      (WidgetTester tester) async {
        const session = AuthSession(
          accessToken: 'tok',
          refreshToken: 'ref',
          accessTokenExpiresAt: 9999999999,
          email: 'letan@hotel.vn',
          userId: 'u1',
          fullName: 'Lễ Tân A',
          roleCode: 'RECEPTION',
          roleName: 'Lễ tân',
          hotels: [HotelInfo(id: 'h1', name: 'Khách sạn VietSage', code: 'VS')],
          selectedHotelId: 'h1',
          scope: 'HOTEL_DESK',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AccountSettingsSheetView(
                session: session,
                activeTargets: const [],
                isSyncing: false,
                isCheckingStatus: false,
                isCheckingUpdate: false,
                isLoggingOut: false,
                appVersionLabel: 'v1.0.0',
                onSyncHotels: () {},
                onCheckPcStatus: () {},
                onSelectHotel: (_) {},
                onToggleHotelDeskScope: (_) {},
                onCheckForUpdates: () {},
                onLogout: () {},
              ),
            ),
          ),
        );

        expect(find.text('Gửi cho quầy chung'), findsNothing);
        expect(find.text('Khách sạn đang trực'), findsOneWidget);
        expect(find.text('Đăng xuất khỏi điện thoại'), findsOneWidget);
      },
    );

    testWidgets(
      'Buong Phong ProfileView matches Scan sheet style and hides setup products by default',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ProfileView(
                staffName: 'Nhân viên A',
                staffRole: 'Buồng phòng',
                email: 'bp@hotel.vn',
                hotelName: 'Khách sạn VietSage',
                appVersionLabel: 'v1.0.0',
                activeSetupProductCount: 12,
                onSyncProfile: () {},
                onManageSetupProductsClick: () {},
                onCheckUpdateClick: () {},
                onLogoutClick: () {},
              ),
            ),
          ),
        );

        expect(find.text('Nhân viên A'), findsOneWidget);
        expect(find.text('bp@hotel.vn • Buồng phòng'), findsOneWidget);
        expect(find.text('Khách sạn đang trực'), findsOneWidget);
        expect(find.text('Khách sạn VietSage'), findsOneWidget);
        expect(find.text('Cập nhật ứng dụng (v1.0.0)'), findsOneWidget);
        expect(find.text('Đăng xuất khỏi điện thoại'), findsOneWidget);

        // Setup products must be hidden by default.
        expect(find.text(BpStrings.manageSetupProducts), findsNothing);
        expect(find.textContaining('sản phẩm khi hoàn tất phòng'), findsNothing);
      },
    );

    testWidgets(
      'Both Scan and Buong Phong logout dialogs show compact title, confirmation text, Thoát and Đăng xuất buttons',
      (WidgetTester tester) async {
        for (final dialog in [
          LogoutConfirmDialogView(onCancel: () {}, onConfirm: () {}),
          ProfileLogoutDialogView(onCancel: () {}, onConfirm: () {}),
        ]) {
          await tester.pumpWidget(MaterialApp(home: Scaffold(body: dialog)));

          expect(find.text('Đăng xuất'), findsNWidgets(2));
          expect(find.text('Xác nhận đăng xuất?'), findsOneWidget);
          expect(find.widgetWithText(TextButton, 'Thoát'), findsOneWidget);
          expect(find.widgetWithText(FilledButton, 'Đăng xuất'), findsOneWidget);
          expect(find.text('Đăng xuất khỏi ứng dụng?'), findsNothing);
          expect(find.text('Hủy'), findsNothing);
        }
      },
    );
  });

  group('TaskDetailView hides room setup', () {
    testWidgets(
      'Hides setup banner, setup button label, and setup result card by default',
      (WidgetTester tester) async {
        const cleaningRoom = RoomModel(
          id: 'r-305',
          roomNumber: '305',
          floor: '3',
          status: 'IN_PROGRESS',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: TaskDetailView(
              room: cleaningRoom,
              isBusy: false,
              setupCheckedCount: 2,
              setupTotalCount: 10,
              onBackClick: () {},
              onStartCleanClick: () {},
              onCompleteClick: () {},
              onRecleanClick: () {},
            ),
          ),
        );

        expect(find.textContaining('Kiểm tra Setup'), findsNothing);
        expect(find.textContaining('setup phòng'), findsNothing);
        expect(find.text('✅  ${BpStrings.completeCleanSimple}'), findsOneWidget);

        final cleanedRoom = cleaningRoom.copyWith(status: 'AVAILABLE');
        const record = RoomSetupRecord(
          roomId: 'r-305',
          roomNumber: '305',
          checkedAt: '2026-01-01T00:00:00Z',
          checkedBy: 'NV A',
          totalItems: 10,
          okCount: 10,
          missingCount: 0,
          missingItems: [],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: TaskDetailView(
              room: cleanedRoom,
              isBusy: false,
              setupRecord: record,
              onBackClick: () {},
              onStartCleanClick: () {},
              onCompleteClick: () {},
              onRecleanClick: () {},
            ),
          ),
        );

        expect(find.textContaining('Kiểm tra Setup OK'), findsNothing);
      },
    );
  });

  group('QrRoomMatcher auto-matches cleaning rooms', () {
    final cleaningRooms = [
      const RoomModel(
        id: 'room-id-404',
        roomNumber: '404',
        floor: '4',
        status: 'PROCESSING',
        taskId: 'task-404',
      ),
      const RoomModel(
        id: 'room-id-305',
        roomNumber: '305',
        floor: '3',
        status: 'PROCESSING',
        taskId: 'task-305',
      ),
    ];

    test('matches plain room number, Vietnamese label, URL, JSON, and ID', () {
      expect(
        QrRoomMatcher.matchRoomInList('305', cleaningRooms)?.roomNumber,
        '305',
      );
      expect(
        QrRoomMatcher.matchRoomInList('Phòng 305 - Tầng 3', cleaningRooms)
            ?.roomNumber,
        '305',
      );
      expect(
        QrRoomMatcher.matchRoomInList('P305', cleaningRooms)?.roomNumber,
        '305',
      );
      expect(
        QrRoomMatcher.matchRoomInList(
          'https://vietsage.com/g/hotel1/305',
          cleaningRooms,
        )?.roomNumber,
        '305',
      );
      expect(
        QrRoomMatcher.matchRoomInList(
          'https://vietsage.com/g/abc?roomNumber=305',
          cleaningRooms,
        )?.roomNumber,
        '305',
      );
      expect(
        QrRoomMatcher.matchRoomInList(
          '{"roomNumber":"305","hotelId":"h1"}',
          cleaningRooms,
        )?.roomNumber,
        '305',
      );
      expect(
        QrRoomMatcher.matchRoomInList(
          'https://vietsage.com/rooms/room-id-305',
          cleaningRooms,
        )?.roomNumber,
        '305',
      );
    });

    test('does not false-match unrelated numbers or non-cleaning rooms', () {
      expect(
        QrRoomMatcher.matchRoomInList('30500', cleaningRooms),
        isNull,
      );
      expect(
        QrRoomMatcher.matchRoomInList('Phòng 201', cleaningRooms),
        isNull,
      );
    });

    test('unwraps nested room API responses and merges cleaning task metadata', () {
      final unwrapped = QrRoomMatcher.unwrapRoomResponse({
        'data': {
          'room': {
            'id': 'room-id-305',
            'roomNumber': '305',
            'floor': '3',
            'status': 'PROCESSING',
          },
        },
      });
      expect(unwrapped, isNotNull);
      expect(unwrapped!.roomNumber, '305');

      final merged = QrRoomMatcher.mergeWithCleaningRoom(unwrapped, cleaningRooms);
      expect(merged.taskId, 'task-305');
      expect(merged.roomNumber, '305');
    });
  });

  group('In-app room alert banner', () {
    testWidgets(
      'displays at top of screen and fades out automatically after displayDuration',
      (WidgetTester tester) async {
        late BuildContext capturedContext;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  capturedContext = context;
                  return const Center(child: Text('Home'));
                },
              ),
            ),
          ),
        );

        NotificationHelper.showAlertBanner(
          capturedContext,
          title: '🔔 PHÒNG CẦN DỌN: PHÒNG 305',
          message: 'Phòng 305 vừa check-out, cần dọn dẹp ngay!',
          displayDuration: const Duration(seconds: 2),
          fadeOutDuration: const Duration(milliseconds: 600),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        final titleFinder = find.text('🔔 PHÒNG CẦN DỌN: PHÒNG 305');
        expect(titleFinder, findsOneWidget);

        // Verify banner is positioned at the top of the screen.
        final bannerTop = tester.getTopLeft(titleFinder).dy;
        final screenHeight = tester.getSize(find.byType(MaterialApp)).height;
        expect(bannerTop, lessThan(screenHeight / 4));

        // Midway through fade-out: opacity should be strictly between 0 and 1.
        await tester.pump(const Duration(seconds: 2));
        await tester.pump(const Duration(milliseconds: 300));
        final opacityWidget = tester.widget<Opacity>(
          find.ancestor(of: titleFinder, matching: find.byType(Opacity)).first,
        );
        expect(opacityWidget.opacity, greaterThan(0.0));
        expect(opacityWidget.opacity, lessThan(1.0));

        // After fade-out completes: banner is removed cleanly.
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();
        expect(titleFinder, findsNothing);
      },
    );
  });
}
