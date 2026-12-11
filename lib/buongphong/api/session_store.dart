import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionStore extends ChangeNotifier {
  static SessionStore? _instance;
  SharedPreferences? _prefs;
  bool _initialized = false;
  int _lastExpiredNoticeTime = 0;

  VoidCallback? onSessionExpired;

  SessionStore._();

  static SessionStore get instance {
    _instance ??= SessionStore._();
    return _instance!;
  }

  Future<void> init() async {
    if (!_initialized) {
      _prefs = await SharedPreferences.getInstance();
      _initialized = true;
    }
  }

  Future<SharedPreferences> _ensurePrefs() async {
    if (!_initialized || _prefs == null) {
      _prefs = await SharedPreferences.getInstance();
      _initialized = true;
    }
    return _prefs!;
  }

  static const String defaultHotelId = 'cmsr8ftxx013h01qp1sjkp8s8';
  static const String defaultHotelName = 'VietSage Hotel';
  static const String defaultBaseUrl = 'https://vietsage.com';
  static const String defaultRoleHousekeeping = 'Nhân viên buồng phòng';
  static const String defaultRoleService = 'Nhân viên phục vụ';

  String get baseUrl => _prefs?.getString('base') ?? defaultBaseUrl;
  String get accessToken => _prefs?.getString('access') ?? '';
  String get refreshToken => _prefs?.getString('refresh') ?? '';
  String get email => _prefs?.getString('email') ?? '';
  String get lastEmail => _prefs?.getString('last_email') ?? '';
  String get password => _prefs?.getString('password') ?? '';
  String get hotelId => _prefs?.getString('hotelId') ?? defaultHotelId;
  String get hotelName => _prefs?.getString('hotelName') ?? defaultHotelName;
  String get cookies => _prefs?.getString('cookies') ?? '';

  bool get isLoggedIn => (_prefs?.getBool('is_logged_in') ?? false) && email.isNotEmpty;
  bool get active => isLoggedIn;

  String get staffName {
    final name = _prefs?.getString('staff_name') ?? '';
    if (name.isEmpty) {
      if (email.isNotEmpty) {
        final saved = _prefs?.getString('map_user_staff_name_${email.toLowerCase()}');
        if (saved != null && saved.isNotEmpty) return saved;
      }
      return staffRole;
    }
    return name;
  }

  String get staffRole {
    final role = _prefs?.getString('staff_role') ?? '';
    if (role.isEmpty) {
      final clean = email.toLowerCase();
      if (clean.contains('phucvu') || clean.contains('service')) {
        return defaultRoleService;
      }
      return defaultRoleHousekeeping;
    }
    return role;
  }

  String getHotelIdForUser(String email) {
    if (email.isEmpty) return defaultHotelId;
    return _prefs?.getString('map_user_hotel_id_${email.toLowerCase().trim()}') ?? defaultHotelId;
  }

  String getHotelNameForUser(String email) {
    if (email.isEmpty) return defaultHotelName;
    return _prefs?.getString('map_user_hotel_name_${email.toLowerCase().trim()}') ?? defaultHotelName;
  }

  Future<void> saveLogin({
    String? baseUrl,
    required String email,
    required String password,
    String? access,
    String? refresh,
    String? hotelId,
    String? hotelName,
    String? staffName,
    String? staffRole,
    String? cookies,
  }) async {
    final prefs = await _ensurePrefs();
    final cleanEmail = email.trim().toLowerCase();
    final fHotelId = (hotelId == null || hotelId.trim().isEmpty) ? defaultHotelId : hotelId.trim();
    final fHotelName = (hotelName == null || hotelName.trim().isEmpty) ? defaultHotelName : hotelName.trim();

    final detectedRole = (staffRole != null && staffRole.trim().isNotEmpty && staffRole != 'null')
        ? staffRole.trim()
        : (cleanEmail.contains('phucvu') || cleanEmail.contains('service')
            ? defaultRoleService
            : defaultRoleHousekeeping);

    final finalStaffName = (staffName != null && staffName.trim().isNotEmpty && staffName != 'null')
        ? staffName.trim()
        : (prefs.getString('map_user_staff_name_$cleanEmail') ?? defaultRoleHousekeeping);

    await prefs.setString('base', (baseUrl == null || baseUrl.isEmpty) ? defaultBaseUrl : baseUrl);
    await prefs.setString('email', cleanEmail);
    await prefs.setString('last_email', cleanEmail);
    await prefs.setString('password', password);
    await prefs.setString('access', access ?? '');
    await prefs.setString('refresh', refresh ?? '');
    await prefs.setString('hotelId', fHotelId);
    await prefs.setString('hotelName', fHotelName);
    await prefs.setString('staff_name', finalStaffName);
    await prefs.setString('staff_role', detectedRole);
    if (cookies != null) {
      await prefs.setString('cookies', cookies);
    }

    await prefs.setString('map_user_hotel_id_$cleanEmail', fHotelId);
    await prefs.setString('map_user_hotel_name_$cleanEmail', fHotelName);
    await prefs.setString('map_user_staff_name_$cleanEmail', finalStaffName);
    await prefs.setBool('is_logged_in', true);

    notifyListeners();
  }

  Future<void> updateTokens(String access, String refresh) async {
    final prefs = await _ensurePrefs();
    if (access.isNotEmpty) await prefs.setString('access', access.trim());
    if (refresh.isNotEmpty) await prefs.setString('refresh', refresh.trim());
    notifyListeners();
  }

  Future<void> saveCookies(String cookies) async {
    final prefs = await _ensurePrefs();
    await prefs.setString('cookies', cookies);
    notifyListeners();
  }

  Future<void> setStaffName(String name) async {
    final prefs = await _ensurePrefs();
    final trimmed = name.trim();
    await prefs.setString('staff_name', trimmed);
    if (email.isNotEmpty && trimmed.isNotEmpty) {
      await prefs.setString('map_user_staff_name_${email.toLowerCase()}', trimmed);
    }
    notifyListeners();
  }

  Future<void> setStaffRole(String role) async {
    final prefs = await _ensurePrefs();
    final trimmed = role.trim().isEmpty ? defaultRoleHousekeeping : role.trim();
    await prefs.setString('staff_role', trimmed);
    notifyListeners();
  }

  Future<void> setHotel(String hotelId, String hotelName) async {
    final prefs = await _ensurePrefs();
    final fId = hotelId.trim().isEmpty ? defaultHotelId : hotelId.trim();
    final fName = hotelName.trim().isEmpty ? defaultHotelName : hotelName.trim();
    await prefs.setString('hotelId', fId);
    await prefs.setString('hotelName', fName);
    if (email.isNotEmpty) {
      await prefs.setString('map_user_hotel_id_${email.toLowerCase()}', fId);
      await prefs.setString('map_user_hotel_name_${email.toLowerCase()}', fName);
    }
    notifyListeners();
  }

  Future<void> logout() async {
    final prefs = await _ensurePrefs();
    await prefs.setBool('is_logged_in', false);
    await prefs.remove('email');
    await prefs.remove('last_email');
    await prefs.remove('password');
    await prefs.remove('access');
    await prefs.remove('refresh');
    await prefs.remove('cookies');
    await prefs.remove('staff_name');
    await prefs.remove('staff_role');
    notifyListeners();
  }

  Future<void> clear() => logout();

  void notifySessionExpired() {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastExpiredNoticeTime < 3000) {
      return;
    }
    _lastExpiredNoticeTime = now;
    logout();
    onSessionExpired?.call();
  }
}
