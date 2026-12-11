import 'package:flutter/material.dart';

import '../../api/model/auth_session.dart';
import 'account_hotel_selector_view.dart';
import 'account_pc_status_card_view.dart';

class AccountSettingsSheetView extends StatelessWidget {
  const AccountSettingsSheetView({
    super.key,
    required this.session,
    required this.activeTargets,
    required this.isSyncing,
    required this.isCheckingStatus,
    required this.isCheckingUpdate,
    required this.isLoggingOut,
    this.showHotelDeskScopeToggle = false,
    this.statusMessage,
    this.appVersionLabel,
    this.updateMessage,
    required this.onSyncHotels,
    required this.onCheckPcStatus,
    required this.onSelectHotel,
    required this.onToggleHotelDeskScope,
    required this.onCheckForUpdates,
    required this.onLogout,
  });

  final AuthSession session;
  final List<ActiveCheckInTarget> activeTargets;
  final bool isSyncing;
  final bool isCheckingStatus;
  final bool isCheckingUpdate;
  final bool isLoggingOut;
  final bool showHotelDeskScopeToggle;
  final String? statusMessage;
  final String? appVersionLabel;
  final String? updateMessage;
  final VoidCallback onSyncHotels;
  final VoidCallback onCheckPcStatus;
  final ValueChanged<String> onSelectHotel;
  final ValueChanged<bool> onToggleHotelDeskScope;
  final VoidCallback onCheckForUpdates;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    const brandTeal = Color(0xFF0F766E);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Account Header
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: brandTeal.withValues(alpha: 0.12),
                  child: const Icon(
                    Icons.person_rounded,
                    color: brandTeal,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.fullName.isNotEmpty
                            ? session.fullName
                            : session.email,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          session.email,
                          if (session.roleName.isNotEmpty) session.roleName,
                        ].join(' • '),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.blueGrey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Đồng bộ lại',
                  onPressed: isSyncing ? null : onSyncHotels,
                  icon: isSyncing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // PC Check-in Box Status Card
            AccountPcStatusCardView(
              activeTargets: activeTargets,
              isCheckingStatus: isCheckingStatus,
              statusMessage: statusMessage,
              onCheckStatus: onCheckPcStatus,
            ),

            const SizedBox(height: 16),

            // Hotel Selector
            const Text(
              'Khách sạn đang trực',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF334155),
              ),
            ),
            const SizedBox(height: 8),
            AccountHotelSelectorView(
              hotels: session.hotels,
              effectiveHotelId: session.effectiveHotelId,
              selectedHotel: session.selectedHotel,
              onSelectHotel: onSelectHotel,
            ),

            const SizedBox(height: 14),

            if (showHotelDeskScopeToggle) ...[
              // Scope toggle: SELF vs HOTEL_DESK
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: SwitchListTile(
                  value: session.isHotelDeskScope,
                  activeThumbColor: brandTeal,
                  title: const Text(
                    'Gửi cho quầy chung',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  subtitle: Text(
                    session.isHotelDeskScope
                        ? 'Đang gửi cho mọi máy tính quầy trong cùng khách sạn (HOTEL_DESK)'
                        : 'Chỉ đổ vào Box Check-in của đúng tài khoản này (SELF)',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blueGrey.shade600,
                    ),
                  ),
                  onChanged: onToggleHotelDeskScope,
                ),
              ),
              const SizedBox(height: 12),
            ],

            // App Update Check tile
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: ListTile(
                dense: true,
                leading: const Icon(
                  Icons.system_update_rounded,
                  color: brandTeal,
                  size: 20,
                ),
                title: Text(
                  appVersionLabel != null
                      ? 'Cập nhật ứng dụng ($appVersionLabel)'
                      : 'Cập nhật ứng dụng',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: Color(0xFF0F172A),
                  ),
                ),
                subtitle: updateMessage != null
                    ? Text(
                        updateMessage!,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blueGrey.shade600,
                        ),
                      )
                    : const Text(
                        'Tự động kiểm tra và cập nhật phiên bản mới',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                trailing: isCheckingUpdate
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : TextButton(
                        onPressed: onCheckForUpdates,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        child: const Text('Kiểm tra'),
                      ),
              ),
            ),

            const SizedBox(height: 16),

            // Logout Button
            OutlinedButton.icon(
              onPressed: isLoggingOut ? null : onLogout,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red.shade700,
                side: BorderSide(color: Colors.red.shade200),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: isLoggingOut
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.logout_rounded, size: 18),
              label: const Text(
                'Đăng xuất khỏi điện thoại',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
