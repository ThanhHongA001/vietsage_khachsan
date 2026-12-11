import 'package:flutter/material.dart';

import 'theme/bp_strings.dart';

class ProfileView extends StatelessWidget {
  final String staffName;
  final String staffRole;
  final String email;
  final String hotelName;
  final String? hotelId;
  final bool isSyncing;
  final bool isCheckingUpdate;
  final bool isLoggingOut;
  final bool showSetupProducts;
  final VoidCallback? onSyncProfile;
  final VoidCallback? onManageSetupProductsClick;
  final int activeSetupProductCount;
  final VoidCallback? onCheckUpdateClick;
  final String? appVersionLabel;
  final String? updateMessage;
  final VoidCallback onLogoutClick;

  const ProfileView({
    super.key,
    required this.staffName,
    required this.staffRole,
    required this.email,
    required this.hotelName,
    this.hotelId,
    this.isSyncing = false,
    this.isCheckingUpdate = false,
    this.isLoggingOut = false,
    this.showSetupProducts = false,
    this.onSyncProfile,
    this.onManageSetupProductsClick,
    this.activeSetupProductCount = 0,
    this.onCheckUpdateClick,
    this.appVersionLabel,
    this.updateMessage,
    required this.onLogoutClick,
  });

  @override
  Widget build(BuildContext context) {
    const brandTeal = Color(0xFF0F766E);
    final displayName = staffName.isNotEmpty
        ? staffName
        : (email.isNotEmpty ? email : BpStrings.defaultRoleHousekeeping);
    final resolvedHotelName =
        hotelName.isNotEmpty ? hotelName : BpStrings.defaultHotelName;
    final subtitleParts = <String>[
      if (email.isNotEmpty) email,
      if (staffRole.isNotEmpty) staffRole,
    ];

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

            // Account Header (same design as Scan AccountSettingsSheetView)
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
                        displayName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      if (subtitleParts.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitleParts.join(' • '),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.blueGrey.shade600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (onSyncProfile != null)
                  IconButton(
                    tooltip: 'Đồng bộ lại',
                    onPressed: isSyncing ? null : onSyncProfile,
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

            // Hotel Card
            const Text(
              'Khách sạn đang trực',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF334155),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.apartment_rounded,
                    size: 20,
                    color: brandTeal,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      resolvedHotelName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Setup Products (temporarily hidden when showSetupProducts == false)
            if (showSetupProducts && onManageSetupProductsClick != null) ...[
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: ListTile(
                  dense: true,
                  leading: const Icon(
                    Icons.checklist_rtl_rounded,
                    color: brandTeal,
                    size: 20,
                  ),
                  title: const Text(
                    BpStrings.manageSetupProducts,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  subtitle: Text(
                    'Đang áp dụng $activeSetupProductCount sản phẩm khi hoàn tất phòng',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: onManageSetupProductsClick,
                ),
              ),
              const SizedBox(height: 12),
            ],

            // App Update Check tile
            if (onCheckUpdateClick != null) ...[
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
                    appVersionLabel != null && appVersionLabel!.isNotEmpty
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
                          onPressed: onCheckUpdateClick,
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text('Kiểm tra'),
                        ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Logout Button (exact same style as Scan)
            OutlinedButton.icon(
              onPressed: isLoggingOut ? null : onLogoutClick,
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
