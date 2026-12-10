import 'package:flutter/material.dart';

import 'theme/bp_colors.dart';
import 'theme/bp_drawables.dart';
import 'theme/bp_strings.dart';

class ProfileHeaderCardView extends StatelessWidget {
  final String staffName;
  final String staffRole;

  const ProfileHeaderCardView({
    super.key,
    required this.staffName,
    required this.staffRole,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: BpColors.brand, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            padding: const EdgeInsets.all(12),
            child: ClipOval(
              child: BpDrawables.appLogo(size: 60),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            staffName.isNotEmpty ? staffName : BpStrings.defaultRoleHousekeeping,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: BpColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: BpColors.brandLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              staffRole.isNotEmpty ? staffRole : BpStrings.defaultRoleHousekeeping,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: BpColors.brand,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
