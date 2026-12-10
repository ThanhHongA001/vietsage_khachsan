import 'package:flutter/material.dart';

import 'profile_action_card_view.dart';
import 'profile_header_card_view.dart';
import 'profile_info_item_view.dart';
import 'theme/bp_colors.dart';
import 'theme/bp_drawables.dart';
import 'theme/bp_strings.dart';

class ProfileView extends StatelessWidget {
  final String staffName;
  final String staffRole;
  final String email;
  final String hotelName;
  final String? hotelId;
  final VoidCallback onBackClick;
  final VoidCallback? onManageSetupProductsClick;
  final int activeSetupProductCount;
  final VoidCallback? onCheckUpdateClick;
  final String appVersionLabel;
  final VoidCallback onLogoutClick;

  const ProfileView({
    super.key,
    required this.staffName,
    required this.staffRole,
    required this.email,
    required this.hotelName,
    this.hotelId,
    required this.onBackClick,
    this.onManageSetupProductsClick,
    this.activeSetupProductCount = 0,
    this.onCheckUpdateClick,
    this.appVersionLabel = '',
    required this.onLogoutClick,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BpColors.background,
      appBar: AppBar(
        backgroundColor: BpColors.brand,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(BpDrawables.icArrowBack, color: Colors.white, size: 20),
          onPressed: onBackClick,
        ),
        title: const Text(
          'Hồ Sơ Cá Nhân',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                ProfileHeaderCardView(
                  staffName: staffName,
                  staffRole: staffRole,
                ),
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  decoration: BpDrawables.bgCard,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ProfileInfoItemView(
                        label: 'Khách sạn',
                        value: hotelName.isNotEmpty ? hotelName : BpStrings.defaultHotelName,
                      ),
                      const Divider(height: 24, color: Color(0xFFF1F5F9)),
                      ProfileInfoItemView(
                        label: 'Email tài khoản',
                        value: email.isNotEmpty ? email : 'Chưa thiết lập',
                      ),
                      const Divider(height: 24, color: Color(0xFFF1F5F9)),
                      ProfileInfoItemView(
                        label: 'Họ và tên',
                        value: staffName.isNotEmpty ? staffName : BpStrings.defaultRoleHousekeeping,
                      ),
                      const Divider(height: 24, color: Color(0xFFF1F5F9)),
                      ProfileInfoItemView(
                        label: 'Bộ phận / Chức danh',
                        value: staffRole.isNotEmpty ? staffRole : BpStrings.defaultRoleHousekeeping,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (onManageSetupProductsClick != null) ...[
                  ProfileActionCardView(
                    icon: Icons.checklist_rtl_rounded,
                    iconColor: BpColors.brand,
                    iconBgColor: BpColors.brandLight,
                    title: BpStrings.manageSetupProducts,
                    subtitle: 'Đang áp dụng $activeSetupProductCount sản phẩm khi hoàn tất phòng',
                    onTap: onManageSetupProductsClick!,
                  ),
                  const SizedBox(height: 12),
                ] else
                  const SizedBox(height: 10),
                if (onCheckUpdateClick != null) ...[
                  ProfileActionCardView(
                    icon: Icons.system_update_rounded,
                    iconColor: BpColors.info,
                    iconBgColor: BpColors.infoLight,
                    title: 'Kiểm tra cập nhật ứng dụng',
                    subtitle: appVersionLabel.isNotEmpty
                        ? 'Phiên bản hiện tại: $appVersionLabel'
                        : 'Tự động kiểm tra và cập nhật phiên bản mới',
                    onTap: onCheckUpdateClick!,
                  ),
                  const SizedBox(height: 20),
                ],
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: onLogoutClick,
                    icon: const Icon(BpDrawables.icLogout, color: BpColors.danger, size: 20),
                    label: const Text(
                      'ĐĂNG XUẤT TÀI KHOẢN',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: BpColors.danger,
                        letterSpacing: 0.5,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BpColors.urgentLight,
                      elevation: 0,
                      side: const BorderSide(color: Color(0xFFFECACA), width: 1),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                const Center(
                  child: Column(
                    children: [
                      Text(
                        'VietSage Housekeeping',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: BpColors.textMuted,
                          letterSpacing: 0.3,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Ứng dụng buồng phòng',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: BpColors.textLight,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
