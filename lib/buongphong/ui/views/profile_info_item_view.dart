import 'package:flutter/material.dart';

import 'theme/bp_colors.dart';

class ProfileInfoItemView extends StatelessWidget {
  final String label;
  final String value;

  const ProfileInfoItemView({
    super.key,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13.5, color: BpColors.textMuted),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: BpColors.textDark,
            ),
          ),
        ],
      ),
    );
  }
}
