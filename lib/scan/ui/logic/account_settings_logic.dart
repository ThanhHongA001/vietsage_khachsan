import 'package:flutter/material.dart';
import 'package:vietsage_khachsan/core/update/auto_update_dialog.dart';
import 'package:vietsage_khachsan/core/update/auto_update_service.dart';

import '../../api/model/auth_session.dart';
import '../../api/vietsage_api_service.dart';
import '../views/account_settings_sheet_view.dart';
import '../views/logout_confirm_dialog_view.dart';

/// Modal bottom sheet showing logged-in receptionist info, hotel selector
/// (`hotels[]`), `"Gửi cho quầy chung"` (`HOTEL_DESK` vs `SELF`) toggle,
/// live PC check-in box status check, hotel context sync, app update check,
/// and Logout.
class AccountSettingsSheet extends StatefulWidget {
  const AccountSettingsSheet({super.key, this.onLogout});

  final VoidCallback? onLogout;

  static Future<void> show(
    BuildContext context, {
    VoidCallback? onLogout,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => AccountSettingsSheet(onLogout: onLogout),
    );
  }

  @override
  State<AccountSettingsSheet> createState() => _AccountSettingsSheetState();
}

class _AccountSettingsSheetState extends State<AccountSettingsSheet> {
  bool _isSyncing = false;
  bool _isCheckingStatus = false;
  bool _isCheckingUpdate = false;
  bool _isLoggingOut = false;
  MobileIntakeStatus? _status;
  String? _statusMessage;
  String? _updateMessage;
  String? _appVersionLabel;

  @override
  void initState() {
    super.initState();
    _checkPcStatus();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    try {
      final info = await AutoUpdateService.instance.getCurrentAppVersion();
      if (mounted) {
        setState(() {
          _appVersionLabel = 'v${info.version}';
        });
      }
    } catch (e) {
      debugPrint('VietSageScan loadAppVersion error: $e');
    }
  }

  Future<void> _checkForUpdates() async {
    if (_isCheckingUpdate) return;
    setState(() {
      _isCheckingUpdate = true;
      _updateMessage = null;
    });
    try {
      await AutoUpdateDialog.checkAndShow(context, silentIfLatest: false);
    } finally {
      if (mounted) {
        setState(() => _isCheckingUpdate = false);
      }
    }
  }

  Future<void> _checkPcStatus() async {
    if (_isCheckingStatus) return;
    setState(() {
      _isCheckingStatus = true;
      _statusMessage = null;
    });
    final result = await VietSageApiService.instance.getIntakeStatus();
    if (!mounted) return;
    setState(() {
      _isCheckingStatus = false;
      _status = result;
      if (result == null) {
        _statusMessage = 'Không kiểm tra được trạng thái PC (kiểm tra mạng).';
      }
    });
  }

  Future<void> _syncHotels() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    await VietSageApiService.instance.syncContext();
    if (!mounted) return;
    setState(() => _isSyncing = false);
    await _checkPcStatus();
  }

  Future<void> _selectHotel(String hotelId) async {
    await VietSageApiService.instance.selectHotel(hotelId);
    await _checkPcStatus();
  }

  Future<void> _toggleHotelDeskScope(bool isHotelDesk) async {
    await VietSageApiService.instance.setScope(
      isHotelDesk ? 'HOTEL_DESK' : 'SELF',
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => LogoutConfirmDialogView(
        onCancel: () => Navigator.pop(ctx, false),
        onConfirm: () => Navigator.pop(ctx, true),
      ),
    );
    if (confirmed != true || !mounted) return;

    final onLogout = widget.onLogout;
    setState(() => _isLoggingOut = true);
    try {
      await VietSageApiService.instance.logout().timeout(
            const Duration(seconds: 5),
            onTimeout: () => VietSageApiService.instance.clearLocalSession(),
          );
    } catch (_) {
      await VietSageApiService.instance.clearLocalSession();
    }
    if (mounted) {
      // Never call raw pop() here: sessionNotifier may already have popped the
      // sheet via popUntil(isFirst), and an extra pop() would pop the root route
      // causing a black screen.
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
    onLogout?.call();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AuthSession?>(
      valueListenable: VietSageApiService.instance.sessionNotifier,
      builder: (context, session, _) {
        if (session == null) {
          return const SizedBox.shrink();
        }

        return AccountSettingsSheetView(
          session: session,
          activeTargets: _status?.activeTargets ?? const [],
          isSyncing: _isSyncing,
          isCheckingStatus: _isCheckingStatus,
          isCheckingUpdate: _isCheckingUpdate,
          isLoggingOut: _isLoggingOut,
          statusMessage: _statusMessage,
          appVersionLabel: _appVersionLabel,
          updateMessage: _updateMessage,
          onSyncHotels: _syncHotels,
          onCheckPcStatus: _checkPcStatus,
          onSelectHotel: _selectHotel,
          onToggleHotelDeskScope: _toggleHotelDeskScope,
          onCheckForUpdates: _checkForUpdates,
          onLogout: _confirmLogout,
        );
      },
    );
  }
}
