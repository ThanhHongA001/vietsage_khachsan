import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'buongphong/api/notification_helper.dart';
import 'buongphong/api/session_store.dart';
import 'buongphong/api/setup_checklist_store.dart';
import 'buongphong/ui/logic/home_logic.dart';
import 'buongphong/ui/views/theme/bp_styles.dart';
import 'core/auth/unified_auth_models.dart';
import 'core/auth/unified_auth_service.dart';
import 'core/auth/unified_login_logic.dart';
import 'core/update/auto_update_dialog.dart';
import 'scan/api/vietsage_api_service.dart';
import 'scan/ui/logic/home_shell_logic.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // Initialize local notifications safely so startup is never blocked.
  try {
    await NotificationHelper.init();
  } catch (e) {
    debugPrint('Notification init error: $e');
  }

  await SessionStore.instance.init();
  await SetupChecklistStore.instance.init();

  runApp(const VietSageKhachSanApp());
}

class VietSageKhachSanApp extends StatefulWidget {
  const VietSageKhachSanApp({
    super.key,
    this.enableAutoUpdate = true,
    this.bootstrapOnStart = true,
    this.initialModule,
    this.authService,
  });

  final bool enableAutoUpdate;
  final bool bootstrapOnStart;
  final AppModule? initialModule;
  final UnifiedAuthService? authService;

  @override
  State<VietSageKhachSanApp> createState() => _VietSageKhachSanAppState();
}

class _VietSageKhachSanAppState extends State<VietSageKhachSanApp>
    with WidgetsBindingObserver {
  static const Duration _autoCheckCooldown = Duration(minutes: 5);

  AppModule? _activeModule;
  bool _isBootstrapping = true;
  DateTime? _lastAutoCheckAt;

  UnifiedAuthService get _auth =>
      widget.authService ?? UnifiedAuthService.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _activeModule = widget.initialModule;
    _isBootstrapping = widget.bootstrapOnStart;

    VietSageApiService.instance.sessionNotifier
        .addListener(_onScanSessionChanged);
    SessionStore.instance.onSessionExpired = _onBuongPhongSessionExpired;

    if (widget.bootstrapOnStart) {
      _bootstrap();
    }

    if (widget.enableAutoUpdate) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkAutoUpdateIfDue();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    VietSageApiService.instance.sessionNotifier
        .removeListener(_onScanSessionChanged);
    if (SessionStore.instance.onSessionExpired == _onBuongPhongSessionExpired) {
      SessionStore.instance.onSessionExpired = null;
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.enableAutoUpdate || state != AppLifecycleState.resumed) return;
    _checkAutoUpdateIfDue();
  }

  Future<void> _bootstrap() async {
    AppModule? restored;
    try {
      restored = await _auth.restoreActiveModule();
    } catch (e) {
      debugPrint('VietSageKhachSanApp bootstrap error: $e');
    }
    if (!mounted) return;
    setState(() {
      _activeModule = restored;
      _isBootstrapping = false;
    });
  }

  void _checkAutoUpdateIfDue() {
    final now = DateTime.now();
    if (_lastAutoCheckAt != null &&
        now.difference(_lastAutoCheckAt!) < _autoCheckCooldown) {
      return;
    }
    final navContext = appNavigatorKey.currentContext;
    if (navContext == null || !navContext.mounted) return;
    _lastAutoCheckAt = now;
    unawaited(
      AutoUpdateDialog.checkAndShow(navContext, silentIfLatest: true),
    );
  }

  void _onScanSessionChanged() {
    if (!mounted) return;
    if (_activeModule == AppModule.scan &&
        !VietSageApiService.instance.isLoggedIn) {
      unawaited(_auth.clearActiveModule());
      appNavigatorKey.currentState?.popUntil((route) => route.isFirst);
      setState(() {
        _activeModule = null;
      });
    }
  }

  void _onBuongPhongSessionExpired() {
    if (!mounted) return;
    if (_activeModule == AppModule.buongPhong) {
      unawaited(_auth.clearActiveModule());
      appNavigatorKey.currentState?.popUntil((route) => route.isFirst);
      setState(() {
        _activeModule = null;
      });
    }
  }

  void _handleLoginSuccess(UnifiedLoginResult result) {
    if (!mounted) return;
    setState(() {
      _activeModule = result.module;
    });
  }

  Future<void> _handleLogout() async {
    await _auth.logoutAll();
    if (!mounted) return;
    appNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(() {
      _activeModule = null;
    });
  }

  ThemeData _buildScanAndLoginTheme() {
    const brandTeal = Color(0xFF0F766E);
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: brandTeal,
        primary: brandTeal,
      ),
      scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.white,
        foregroundColor: Color(0xFF0F172A),
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = _activeModule == AppModule.buongPhong
        ? BpStyles.lightTheme
        : _buildScanAndLoginTheme();

    return MaterialApp(
      title: 'vietsage_khachsan',
      navigatorKey: appNavigatorKey,
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: _buildHome(),
    );
  }

  Widget _buildHome() {
    if (_isBootstrapping) {
      return const _BootstrapSplashView();
    }

    return switch (_activeModule) {
      AppModule.scan => ScanHomeShell(
          onLogout: _handleLogout,
        ),
      AppModule.buongPhong => BuongPhongHomePage(
          onLogout: _handleLogout,
        ),
      null => UnifiedLoginLogicPage(
          onLoginSuccess: _handleLoginSuccess,
          authService: _auth,
          loadVersionOnInit: widget.enableAutoUpdate,
        ),
    };
  }
}

class _BootstrapSplashView extends StatelessWidget {
  const _BootstrapSplashView();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFFF8FAFC),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Color(0xFF0F766E)),
            SizedBox(height: 14),
            Text(
              'Đang kiểm tra phiên đăng nhập...',
              style: TextStyle(color: Color(0xFF475569)),
            ),
          ],
        ),
      ),
    );
  }
}
