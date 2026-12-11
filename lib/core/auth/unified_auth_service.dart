import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../buongphong/api/api_manager.dart';
import '../../buongphong/api/error/api_error.dart';
import '../../buongphong/api/model/auth_response.dart';
import '../../buongphong/api/model/login_request.dart';
import '../../buongphong/api/session_store.dart';
import '../../buongphong/api/setup_checklist_store.dart';
import '../../scan/api/model/auth_session.dart';
import '../../scan/api/vietsage_api_service.dart';
import 'unified_auth_models.dart';
import 'unified_login_view.dart';

/// Coordinates authentication, role-based auto-routing, and session persistence
/// across both [AppModule.scan] and [AppModule.buongPhong].
class UnifiedAuthService {
  UnifiedAuthService({
    VietSageApiService? scanApi,
    SessionStore? buongPhongSession,
    SetupChecklistStore? setupChecklistStore,
  })  : _scanApi = scanApi ?? VietSageApiService.instance,
        _bpSession = buongPhongSession ?? SessionStore.instance,
        _setupStore = setupChecklistStore ?? SetupChecklistStore.instance;

  static final UnifiedAuthService instance = UnifiedAuthService();

  static const String _activeModuleKey = 'unified_active_module_v1';
  static const String _lastEmailKey = 'unified_last_email_v1';

  final VietSageApiService _scanApi;
  final SessionStore _bpSession;
  final SetupChecklistStore _setupStore;

  /// Restores persisted sessions on app startup and determines which module
  /// (if any) should be opened immediately.
  Future<AppModule?> restoreActiveModule() async {
    final prefs = await SharedPreferences.getInstance();
    await _bpSession.init();
    await _setupStore.init();
    final scanSession = await _scanApi.restoreSession();

    final hasScan = scanSession != null && scanSession.accessToken.isNotEmpty;
    final hasBp = _bpSession.isLoggedIn;
    final savedModule = AppModule.fromStorageKey(prefs.getString(_activeModuleKey));

    if (savedModule == AppModule.scan && hasScan) {
      unawaited(_scanApi.syncContext());
      return AppModule.scan;
    }
    if (savedModule == AppModule.buongPhong && hasBp) {
      return AppModule.buongPhong;
    }
    if (hasScan) {
      await _persistActiveModule(AppModule.scan);
      unawaited(_scanApi.syncContext());
      return AppModule.scan;
    }
    if (hasBp) {
      await _persistActiveModule(AppModule.buongPhong);
      return AppModule.buongPhong;
    }

    await prefs.remove(_activeModuleKey);
    return null;
  }

  Future<String> getLastEmail() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_lastEmailKey) ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<void> _persistActiveModule(AppModule module, {String? email}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activeModuleKey, module.storageKey);
    if (email != null && email.trim().isNotEmpty) {
      await prefs.setString(_lastEmailKey, email.trim().toLowerCase());
    }
  }

  Future<void> clearActiveModule() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_activeModuleKey);
      await prefs.remove(_lastEmailKey);
    } catch (e) {
      debugPrint('UnifiedAuthService clearActiveModule error: $e');
    }
  }

  /// Signs in using explicit [mode] or automatic detection ([UnifiedLoginMode.auto]).
  Future<UnifiedLoginResult> login({
    required String email,
    required String password,
    required UnifiedLoginMode mode,
    ValueChanged<String>? onStatusHint,
  }) async {
    final cleanEmail = email.trim();
    switch (mode) {
      case UnifiedLoginMode.scan:
        return _loginScanOnly(
          email: cleanEmail,
          password: password,
          onStatusHint: onStatusHint,
        );
      case UnifiedLoginMode.buongPhong:
        return _loginBuongPhongOnly(
          email: cleanEmail,
          password: password,
          onStatusHint: onStatusHint,
        );
      case UnifiedLoginMode.auto:
        return _loginAuto(
          email: cleanEmail,
          password: password,
          onStatusHint: onStatusHint,
        );
    }
  }

  Future<UnifiedLoginResult> _loginScanOnly({
    required String email,
    required String password,
    ValueChanged<String>? onStatusHint,
  }) async {
    onStatusHint?.call('Đang đăng nhập hệ thống Scan...');
    try {
      final session = await _scanApi.login(email: email, password: password);
      await _clearBuongPhongSession();
      await _persistActiveModule(AppModule.scan, email: email);
      return UnifiedLoginResult(
        module: AppModule.scan,
        account: UnifiedAccountSummary.fromScanSession(session),
        scanSession: session,
      );
    } on VietSageApiException catch (e) {
      throw UnifiedAuthException(
        e.message,
        statusCode: e.statusCode,
        isNetworkError: e.statusCode == null,
      );
    }
  }

  Future<UnifiedLoginResult> _loginBuongPhongOnly({
    required String email,
    required String password,
    ValueChanged<String>? onStatusHint,
  }) async {
    onStatusHint?.call('Đang đăng nhập hệ thống Buồng phòng...');
    final response = await _performBuongPhongLogin(email, password);
    await _scanApi.clearLocalSession();
    await _persistActiveModule(AppModule.buongPhong, email: email);
    return UnifiedLoginResult(
      module: AppModule.buongPhong,
      account: UnifiedAccountSummary.fromBuongPhong(
        email: email,
        response: response,
      ),
      buongPhongSession: response,
    );
  }

  Future<UnifiedLoginResult> _loginAuto({
    required String email,
    required String password,
    ValueChanged<String>? onStatusHint,
  }) async {
    // Fast path for obvious housekeeping/service accounts.
    if (UnifiedRoleClassifier.isHousekeepingEmailHint(email)) {
      try {
        return await _loginBuongPhongOnly(
          email: email,
          password: password,
          onStatusHint: onStatusHint,
        );
      } on UnifiedAuthException catch (bpErr) {
        if (bpErr.isNetworkError || bpErr.statusCode == 429) {
          rethrow;
        }
        onStatusHint?.call('Đang thử xác thực tài khoản Scan...');
        try {
          return await _loginScanOnly(
            email: email,
            password: password,
            onStatusHint: onStatusHint,
          );
        } on UnifiedAuthException {
          throw bpErr;
        }
      }
    }

    // Standard auto path: verify via Scanner API first to read role & permissions.
    onStatusHint?.call('Đang kiểm tra tài khoản lễ tân / Scan...');
    AuthSession? scanSession;
    VietSageApiException? scanError;
    try {
      scanSession = await _scanApi.login(email: email, password: password);
    } on VietSageApiException catch (e) {
      scanError = e;
    }

    if (scanSession != null) {
      final resolved =
          UnifiedRoleClassifier.resolveModuleFromScanSession(scanSession);
      if (resolved == AppModule.buongPhong) {
        onStatusHint?.call(
          'Phát hiện tài khoản Buồng phòng, đang khởi tạo phiên làm việc...',
        );
        try {
          return await _loginBuongPhongOnly(
            email: email,
            password: password,
            onStatusHint: onStatusHint,
          );
        } on UnifiedAuthException {
          // If housekeeping endpoint fails despite scanner login working,
          // keep the valid scanner session so the user isn't locked out.
        }
      }

      await _clearBuongPhongSession();
      await _persistActiveModule(AppModule.scan, email: email);
      return UnifiedLoginResult(
        module: AppModule.scan,
        account: UnifiedAccountSummary.fromScanSession(scanSession),
        scanSession: scanSession,
      );
    }

    // Stop early on network/timeout/rate-limit errors so we don't double-wait.
    if (scanError != null &&
        (scanError.statusCode == null || scanError.statusCode == 429)) {
      throw UnifiedAuthException(
        scanError.message,
        statusCode: scanError.statusCode,
        isNetworkError: scanError.statusCode == null,
      );
    }

    // Fallback to Buong Phong authentication (e.g. 403 no scanner role or non-scanner account).
    onStatusHint?.call('Đang kiểm tra tài khoản Buồng phòng...');
    try {
      return await _loginBuongPhongOnly(
        email: email,
        password: password,
        onStatusHint: onStatusHint,
      );
    } on UnifiedAuthException catch (bpErr) {
      if (bpErr.isNetworkError) rethrow;
      if (scanError?.statusCode == 401 && bpErr.statusCode == 401) {
        throw const UnifiedAuthException(
          'Email hoặc mật khẩu không chính xác.',
          statusCode: 401,
        );
      }
      throw UnifiedAuthException(
        bpErr.message.isNotEmpty
            ? bpErr.message
            : (scanError?.message ?? 'Đăng nhập thất bại. Vui lòng thử lại.'),
        statusCode: bpErr.statusCode ?? scanError?.statusCode,
      );
    }
  }

  Future<AuthResponse> _performBuongPhongLogin(
    String email,
    String password,
  ) async {
    await _bpSession.init();
    await _setupStore.init();

    var preferredHotelId = _bpSession.getHotelIdForUser(email);
    if (preferredHotelId.isEmpty) {
      preferredHotelId = SessionStore.defaultHotelId;
    }

    ApiManager.reset();
    final apiManager = ApiManager.getInstance(_bpSession);
    final completer = Completer<AuthResponse>();

    apiManager.auth.login(
      LoginRequest(
        email: email,
        password: password,
        hotelId: preferredHotelId,
      ),
      onSuccess: (response) async {
        try {
          final finalHotelId = response.hotelId.isNotEmpty
              ? response.hotelId
              : preferredHotelId;
          await _bpSession.saveLogin(
            baseUrl: SessionStore.defaultBaseUrl,
            email: email,
            password: password,
            access: response.accessToken,
            refresh: response.refreshToken,
            hotelId: finalHotelId,
            hotelName: response.hotelName,
            staffName: response.staffName,
            staffRole: response.staffRole,
            cookies: apiManager.client.cookiesString,
          );
          if (!completer.isCompleted) {
            completer.complete(
              AuthResponse(
                accessToken: response.accessToken,
                refreshToken: response.refreshToken,
                hotelId: finalHotelId,
                hotelName: response.hotelName.isNotEmpty
                    ? response.hotelName
                    : _bpSession.hotelName,
                staffName: response.staffName.isNotEmpty
                    ? response.staffName
                    : _bpSession.staffName,
                staffRole: response.staffRole.isNotEmpty
                    ? response.staffRole
                    : _bpSession.staffRole,
              ),
            );
          }
        } catch (e) {
          if (!completer.isCompleted) {
            completer.completeError(
              UnifiedAuthException('Không thể lưu phiên đăng nhập: $e'),
            );
          }
        }
      },
      onError: (ApiError error) {
        if (!completer.isCompleted) {
          completer.completeError(_mapBuongPhongError(error));
        }
      },
    );

    return completer.future;
  }

  UnifiedAuthException _mapBuongPhongError(ApiError error) {
    final msg = error.message;
    final isDnsOrNetwork = msg.contains('Unable to resolve host') ||
        msg.contains('No address associated') ||
        msg.contains('SocketException') ||
        error.errorType == 'DNS_NETWORK_ERROR' ||
        error.status == 0;

    if (isDnsOrNetwork) {
      return const UnifiedAuthException(
        'Không thể kết nối tới máy chủ vietsage.com. Vui lòng kiểm tra Wi-Fi / 4G hoặc DNS và thử lại.',
        isNetworkError: true,
      );
    }

    return UnifiedAuthException(
      msg.isNotEmpty ? msg : 'Sai email hoặc mật khẩu đăng nhập.',
      statusCode: error.status,
    );
  }

  Future<void> _clearBuongPhongSession() async {
    await _bpSession.init();
    if (_bpSession.isLoggedIn) {
      await _bpSession.clear();
    }
    ApiManager.reset();
  }

  /// Logs out of both modules and clears persisted active-module state.
  Future<void> logoutAll() async {
    await clearActiveModule();
    await _scanApi.clearLocalSession();
    await _clearBuongPhongSession();
  }
}
