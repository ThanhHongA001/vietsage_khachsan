import 'package:flutter_test/flutter_test.dart';

import 'package:vietsage_khachsan/buongphong/api/model/auth_response.dart';
import 'package:vietsage_khachsan/buongphong/api/model/room_model.dart';
import 'package:vietsage_khachsan/buongphong/api/model/task_model.dart';
import 'package:vietsage_khachsan/buongphong/api/model/user_profile_model.dart';
import 'package:vietsage_khachsan/core/auth/unified_auth_models.dart';
import 'package:vietsage_khachsan/scan/api/model/auth_session.dart';
import 'package:vietsage_khachsan/scan/api/model/scan_record.dart';

void main() {
  group('UnifiedAuthModels & Role Classifier', () {
    test('AppModule storageKey round-trip', () {
      expect(
        AppModule.fromStorageKey(AppModule.scan.storageKey),
        AppModule.scan,
      );
      expect(
        AppModule.fromStorageKey(AppModule.buongPhong.storageKey),
        AppModule.buongPhong,
      );
      expect(AppModule.fromStorageKey('unknown'), isNull);
    });

    test('Classifies housekeeping & service roles to Buong Phong', () {
      final housekeepingSession = AuthSession.fromLoginResponse({
        'accessToken': 'tok',
        'refreshToken': 'ref',
        'accessTokenExpiresAt': 9999999999999,
        'email': 'nv@hotel.vn',
        'userId': 'u1',
        'roleCode': 'HOUSEKEEPING',
        'roleName': 'Nhân viên buồng phòng',
        'hotels': [],
      });

      expect(
        UnifiedRoleClassifier.resolveModuleFromScanSession(housekeepingSession),
        AppModule.buongPhong,
      );
      expect(
        UnifiedRoleClassifier.isHousekeepingEmailHint('housekeeping@hotel.vn'),
        isTrue,
      );
      expect(
        UnifiedRoleClassifier.isHousekeepingEmailHint('phucvu01@hotel.vn'),
        isTrue,
      );
      expect(
        UnifiedRoleClassifier.isHousekeepingEmailHint('letan@hotel.vn'),
        isFalse,
      );
    });

    test('Classifies reception/manager roles to Scan', () {
      final receptionSession = AuthSession.fromLoginResponse({
        'accessToken': 'tok',
        'refreshToken': 'ref',
        'accessTokenExpiresAt': 9999999999999,
        'email': 'letan@hotel.vn',
        'userId': 'u2',
        'fullName': 'Nguyễn Lễ Tân',
        'roleCode': 'RECEPTIONIST',
        'roleName': 'Lễ tân',
        'hotels': [
          {
            'id': 'h1',
            'code': 'VS01',
            'name': 'VietSage Central',
            'canUseScanner': true,
          },
        ],
      });

      expect(
        UnifiedRoleClassifier.resolveModuleFromScanSession(receptionSession),
        AppModule.scan,
      );

      final summary = UnifiedAccountSummary.fromScanSession(receptionSession);
      expect(summary.module, AppModule.scan);
      expect(summary.displayName, 'Nguyễn Lễ Tân');
      expect(summary.hotelName, 'VietSage Central');
    });

    test('UnifiedAccountSummary builds from BuongPhong AuthResponse', () {
      final authResp = AuthResponse(
        accessToken: 'a',
        refreshToken: 'r',
        hotelId: 'h2',
        hotelName: 'VietSage Resort',
        staffName: 'Trần Buồng Phòng',
        staffRole: 'Nhân viên buồng phòng',
      );

      final summary = UnifiedAccountSummary.fromBuongPhong(
        email: 'bp@hotel.vn',
        response: authResp,
      );
      expect(summary.module, AppModule.buongPhong);
      expect(summary.hotelId, 'h2');
      expect(summary.displayName, 'Trần Buồng Phòng');
    });
  });

  group('Domain models compatibility (Scan & Buong Phong)', () {
    test('Buong Phong RoomModel, TaskModel & UserProfileModel parse JSON', () {
      final room = RoomModel.fromJson({
        'id': 'r101',
        'roomNumber': '101',
        'floor': '1',
        'roomType': 'Deluxe',
        'status': 'PROCESSING',
      });
      expect(room.id, 'r101');
      expect(room.roomNumber, '101');
      expect(room.status, 'PROCESSING');

      final task = TaskModel.fromJson({
        'id': 't1',
        'roomId': 'r101',
        'roomNumber': '101',
        'status': 'IN_PROGRESS',
        'priority': 'HIGH',
      });
      expect(task.id, 't1');
      expect(task.status, 'IN_PROGRESS');

      final profile = UserProfileModel.fromJson({
        'id': 'u3',
        'email': 'hk@hotel.vn',
        'fullName': 'Lê Thị A',
        'activeRole': {'code': 'HOUSEKEEPING', 'name': 'Nhân viên buồng phòng'},
      });
      expect(profile.name, 'Lê Thị A');
      expect(profile.roleCode, 'HOUSEKEEPING');
    });

    test('Scan ScanRecord serializes and deserializes cleanly', () {
      final record = ScanRecord(
        id: 1,
        documentType: DocumentType.cccd,
        scanSource: ScanSource.cccdQr,
        fullName: 'NGUYEN VAN A',
        documentNumber: '001200012345',
        dateOfBirth: '01/01/2000',
        gender: 'Nam',
        nationality: 'VNM',
        address: 'Hà Nội',
        scannedAt: DateTime(2026, 12, 10, 9, 0),
      );
      final restored = ScanRecord.fromDbMap(record.toDbMap());
      expect(restored.fullName, 'NGUYEN VAN A');
      expect(restored.documentNumber, '001200012345');
      expect(restored.documentType, DocumentType.cccd);
      expect(restored.scanSource, ScanSource.cccdQr);
    });
  });
}
