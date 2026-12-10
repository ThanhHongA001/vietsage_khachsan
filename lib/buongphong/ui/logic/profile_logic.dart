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

  const ProfileLogicPage({
    super.key,
    this.onLogout,
  });

  @override
  State<ProfileLogicPage> createState() => _ProfileLogicPageState();
}

class _ProfileLogicPageState extends State<ProfileLogicPage> {
  late final SessionStore _session;
  late final SetupChecklistStore _setupStore;
  late final ApiClient _api;
  int _activeSetupProductCount = 0;
  String _appVersionLabel = '';

  @override
  void initState() {
    super.initState();
    _session = SessionStore.instance;
    _setupStore = SetupChecklistStore.instance;
    _api = ApiManager.getInstance(_session).client;

    _loadSetupProductCount();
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
        _appVersionLabel = '';
      });
    }
  }

  Future<void> _loadSetupProductCount() async {
    await _session.init();
    await _setupStore.init();
    if (!mounted) return;
    setState(() {
      _activeSetupProductCount = _setupStore.getActiveProducts(_session.hotelId).length;
    });
  }

  Future<void> _openSetupProductManager() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const SetupProductManagerLogicPage()),
    );
    if (!mounted) return;
    _loadSetupProductCount();
  }

  void _fetchProfile() {
    _api.fetchUserProfile((name, role, hotelId, hotelName, error) {
      if (error == null && mounted) {
        if (name.isNotEmpty && name != 'null') _session.setStaffName(name);
        if (role.isNotEmpty && role != 'null') _session.setStaffRole(role);
        if (hotelName.isNotEmpty) _session.setHotel(_session.hotelId, hotelName);
        setState(() {});
      }
    });
  }

  Future<void> _performLogout() async {
    final onLogout = widget.onLogout;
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

  void _confirmLogout() {
    showDialog<void>(
      context: context,
      builder: (ctx) => ProfileLogoutDialogView(
        onCancel: () => Navigator.of(ctx).pop(),
        onConfirm: () async {
          Navigator.of(ctx).pop();
          await _performLogout();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ProfileView(
      staffName: _session.staffName,
      staffRole: _session.staffRole,
      email: _session.email,
      hotelName: _session.hotelName,
      hotelId: _session.hotelId,
      activeSetupProductCount: _activeSetupProductCount,
      onManageSetupProductsClick: _openSetupProductManager,
      appVersionLabel: _appVersionLabel,
      onCheckUpdateClick: () => AutoUpdateDialog.checkAndShow(context, silentIfLatest: false),
      onBackClick: () => Navigator.of(context).pop(),
      onLogoutClick: _confirmLogout,
    );
  }
}
