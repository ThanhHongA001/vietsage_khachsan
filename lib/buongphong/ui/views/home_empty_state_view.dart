import 'package:flutter/material.dart';

import 'theme/bp_colors.dart';
import 'theme/bp_strings.dart';

class HomeEmptyStateView extends StatelessWidget {
  final bool isFiltered;

  const HomeEmptyStateView({
    super.key,
    this.isFiltered = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 90),
        Center(
          child: Text(
            isFiltered ? '🔍' : '✨',
            style: const TextStyle(fontSize: 48),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: Text(
            isFiltered ? 'Không tìm thấy phòng phù hợp' : BpStrings.allRoomsClean,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: BpColors.textDark,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            isFiltered
                ? 'Hãy thử từ khóa khác hoặc chọn bộ lọc "Tất cả".'
                : BpStrings.allRoomsCleanSub,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              color: BpColors.textMuted,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
