import '../../buongphong/api/model/auth_response.dart';
import '../../scan/api/model/auth_session.dart';

/// Active functional module inside the unified VietSage Khach San app.
enum AppModule {
  scan,
  buongPhong;

  String get storageKey => switch (this) {
        AppModule.scan => 'scan',
        AppModule.buongPhong => 'buong_phong',
      };

  String get displayName => switch (this) {
        AppModule.scan => 'Scan giấy tờ',
        AppModule.buongPhong => 'Buồng phòng',
      };

  static AppModule? fromStorageKey(String? raw) {
    switch (raw?.trim().toLowerCase()) {
      case 'scan':
        return AppModule.scan;
      case 'buong_phong':
      case 'buongphong':
      case 'housekeeping':
        return AppModule.buongPhong;
      default:
        return null;
    }
  }
}

/// Normalized account summary shared between Scan and Buong Phong modules.
class UnifiedAccountSummary {
  const UnifiedAccountSummary({
    required this.module,
    required this.email,
    this.displayName = '',
    this.roleName = '',
    this.roleCode = '',
    this.hotelId = '',
    this.hotelName = '',
  });

  final AppModule module;
  final String email;
  final String displayName;
  final String roleName;
  final String roleCode;
  final String hotelId;
  final String hotelName;

  factory UnifiedAccountSummary.fromScanSession(AuthSession session) {
    final hotel = session.selectedHotel;
    return UnifiedAccountSummary(
      module: AppModule.scan,
      email: session.email,
      displayName: session.fullName.isNotEmpty ? session.fullName : session.email,
      roleName: session.roleName.isNotEmpty ? session.roleName : session.roleCode,
      roleCode: session.roleCode,
      hotelId: hotel?.id ?? session.effectiveHotelId ?? '',
      hotelName: hotel?.name ?? '',
    );
  }

  factory UnifiedAccountSummary.fromBuongPhong({
    required String email,
    required AuthResponse response,
  }) {
    return UnifiedAccountSummary(
      module: AppModule.buongPhong,
      email: email,
      displayName: response.staffName.isNotEmpty ? response.staffName : email,
      roleName: response.staffRole,
      roleCode: '',
      hotelId: response.hotelId,
      hotelName: response.hotelName,
    );
  }
}

/// Result returned when unified login succeeds.
class UnifiedLoginResult {
  const UnifiedLoginResult({
    required this.module,
    required this.account,
    this.scanSession,
    this.buongPhongSession,
  });

  final AppModule module;
  final UnifiedAccountSummary account;
  final AuthSession? scanSession;
  final AuthResponse? buongPhongSession;
}

/// Unified authentication exception with user-friendly Vietnamese message.
class UnifiedAuthException implements Exception {
  const UnifiedAuthException(
    this.message, {
    this.statusCode,
    this.isNetworkError = false,
  });

  final String message;
  final int? statusCode;
  final bool isNetworkError;

  @override
  String toString() => message;
}

/// Role & email classification helpers for automatic routing between
/// VietSage Scan (Reception/Check-in) and VietSage Buong Phong (Housekeeping).
class UnifiedRoleClassifier {
  UnifiedRoleClassifier._();

  static bool isHousekeepingOrServiceRole(String? roleCode, String? roleName) {
    final combined = '${roleCode ?? ''} ${roleName ?? ''}'.trim().toUpperCase();
    if (combined.isEmpty) return false;
    const markers = [
      'HOUSEKEEPING',
      'BUONG_PHONG',
      'BUONGPHONG',
      'BUỒNG PHÒNG',
      'PHUC_VU',
      'PHUCVU',
      'PHỤC VỤ',
      'SERVICE',
      'WAITER',
      'CLEANER',
      'MAID',
    ];
    return markers.any(combined.contains);
  }

  static bool isReceptionOrScannerRole(String? roleCode, String? roleName) {
    final combined = '${roleCode ?? ''} ${roleName ?? ''}'.trim().toUpperCase();
    if (combined.isEmpty) return false;
    const markers = [
      'RECEPTION',
      'LE_TAN',
      'LETAN',
      'LỄ TÂN',
      'FRONT_DESK',
      'FRONTDESK',
      'SCANNER',
      'ADMIN',
      'OWNER',
      'MANAGER',
      'QUẢN LÝ',
    ];
    return markers.any(combined.contains);
  }

  static bool isHousekeepingEmailHint(String email) {
    final lower = email.trim().toLowerCase();
    return lower.startsWith('housekeeping') ||
        lower.startsWith('buongphong') ||
        lower.startsWith('buong_phong') ||
        lower.startsWith('phucvu') ||
        lower.contains('housekeeping@') ||
        lower.contains('buongphong@') ||
        lower.contains('phucvu@');
  }

  /// Decides which module should open after a successful Scanner API login.
  static AppModule resolveModuleFromScanSession(AuthSession session) {
    if (isHousekeepingOrServiceRole(session.roleCode, session.roleName) &&
        !isReceptionOrScannerRole(session.roleCode, session.roleName)) {
      return AppModule.buongPhong;
    }
    return AppModule.scan;
  }
}
