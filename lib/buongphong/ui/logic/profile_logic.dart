import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vietsage_khachsan/core/update/auto_update_dialog.dart';
import 'package:vietsage_khachsan/core/update/auto_update_service.dart';

import '../../api/api_client.dart';
import '../../api/api_manager.dart';
import '../../api/session_store.dart';
import '../../api/setup_checklist_store.dart';
import '../views/profile_logout_dialog_view.dart';
import '../views/profile_view.dart';
import 'setup_product_manager_logic.dart';

class ProfileLogicPage extends StatefulWidget {
  final VoidCallback? onLogout;
  final bool showSetupProducts;

  const ProfileLogicPage({
    super.key,
    this.onLogout,
    this.showSetupProducts = false,
  });

  static Future<void> show(
    BuildContext context, {
    VoidCallback? onLogout,
    bool showSetupProducts = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ProfileLogicPage(
        onLogout: onLogout,
        showSetupProducts: showSetupProducts,
      ),
    );
  }

  @override
  State<ProfileLogicPage> createState() => _ProfileLogicPageState();
}

class _ProfileLogicPageState extends State<ProfileLogicPage> {
  late final SessionStore _session;
  late final SetupChecklistStore _setupStore;
  late final ApiClient _api;
  int _activeSetupProductCount = 0;
  String? _appVersionLabel;
  bool _isSyncing = false;
  bool _isCheckingUpdate = false;
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    _session = SessionStore.instance;
    _setupStore = SetupChecklistStore.instance;
    _api = ApiManager.getInstance(_session).client;

    if (widget.showSetupProducts) {
      _loadSetupProductCount();
    }
    _loadAppVersion();
    _fetchProfile();
  }

  Future<void> _loadAppVersion() async {
    try {
      final info = await AutoUpdateService.instance.getCurrentAppVersion();
      if (!mounted) return;
      setState(() {
        _appVersionLabel = 'v${info.version}';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _appVersionLabel = null;
      });
    }
  }

  Future<void> _loadSetupProductCount() async {
    await _session.init();
    await _setupStore.init();
    if (!mounted) return;
    setState(() {
      _activeSetupProductCount =
          _setupStore.getActiveProducts(_session.hotelId).length;
    });
  }

  Future<void> _openSetupProductManager() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const SetupProductManagerLogicPage()),
    );
    if (!mounted) return;
    _loadSetupProductCount();
  }

  Future<void> _fetchProfile({bool showSyncIndicator = false}) async {
    if (_isSyncing) return;
    if (showSyncIndicator && mounted) {
      setState(() => _isSyncing = true);
    }

    final completer = Completer<void>();
    _api.fetchUserProfile((name, role, hotelId, hotelName, error) {
      if (error == null && mounted) {
        if (name.isNotEmpty && name != 'null') _session.setStaffName(name);
        if (role.isNotEmpty && role != 'null') _session.setStaffRole(role);
        if (hotelName.isNotEmpty) _session.setHotel(_session.hotelId, hotelName);
      }
      if (!completer.isCompleted) {
        completer.complete();
      }
    });

    await completer.future.timeout(
      const Duration(seconds: 8),
      onTimeout: () {},
    );
    if (mounted) {
      setState(() => _isSyncing = false);
    }
  }

  Future<void> _checkForUpdates() async {
    if (_isCheckingUpdate) return;
    setState(() => _isCheckingUpdate = true);
    try {
      await AutoUpdateDialog.checkAndShow(context, silentIfLatest: false);
    } finally {
      if (mounted) {
        setState(() => _isCheckingUpdate = false);
      }
    }
  }

  Future<void> _performLogout() async {
    final onLogout = widget.onLogout;
    setState(() => _isLoggingOut = true);
    final completer = Completer<void>();
    ApiManager.getInstance(SessionStore.instance).client.logout((_, _) {
      if (!completer.isCompleted) {
        completer.complete();
      }
    });
    await completer.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () {},
    );

    await SessionStore.instance.clear();
    ApiManager.reset();

    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
    onLogout?.call();
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => ProfileLogoutDialogView(
        onCancel: () => Navigator.of(ctx).pop(false),
        onConfirm: () => Navigator.of(ctx).pop(true),
      ),
    );
    if (confirmed != true || !mounted) return;
    await _performLogout();
  }

  @override
  Widget build(BuildContext context) {
    return ProfileView(
      staffName: _session.staffName,
      staffRole: _session.staffRole,
      email: _session.email,
      hotelName: _session.hotelName,
      hotelId: _session.hotelId,
      isSyncing: _isSyncing,
      isCheckingUpdate: _isCheckingUpdate,
      isLoggingOut: _isLoggingOut,
      showSetupProducts: widget.showSetupProducts,
      activeSetupProductCount: _activeSetupProductCount,
      onManageSetupProductsClick:
          widget.showSetupProducts ? _openSetupProductManager : null,
      appVersionLabel: _appVersionLabel,
      onSyncProfile: () => _fetchProfile(showSyncIndicator: true),
      onCheckUpdateClick: _checkForUpdates,
      onLogoutClick: _confirmLogout,
    );
  }
}
