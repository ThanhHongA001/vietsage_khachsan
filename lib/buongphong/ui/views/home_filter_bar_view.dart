import 'package:flutter/material.dart';

import 'theme/bp_colors.dart';
import 'theme/bp_strings.dart';

class HomeFilterBarView extends StatelessWidget {
  final int totalCount;
  final String selectedStatusFilter;
  final TextEditingController? searchController;
  final ValueChanged<String>? onStatusFilterChanged;
  final ValueChanged<String>? onSearchChanged;

  const HomeFilterBarView({
    super.key,
    required this.totalCount,
    this.selectedStatusFilter = 'ALL',
    this.searchController,
    this.onStatusFilterChanged,
    this.onSearchChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    totalCount > 0
                        ? '${BpStrings.roomsToClean} ($totalCount)'
                        : BpStrings.roomsToClean,
                    style: const TextStyle(
                      fontSize: 17.5,
                      fontWeight: FontWeight.bold,
                      color: BpColors.textDark,
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    BpStrings.swipeHint,
                    style: TextStyle(
                      fontSize: 12,
                      color: BpColors.textLight,
                    ),
                  ),
                ],
              ),
              if (onSearchChanged != null || onStatusFilterChanged != null) ...[
                const SizedBox(height: 10),
                if (onSearchChanged != null)
                  SizedBox(
                    height: 42,
                    child: TextField(
                      controller: searchController,
                      onChanged: onSearchChanged,
                      style: const TextStyle(fontSize: 14, color: BpColors.textDark),
                      decoration: InputDecoration(
                        hintText: 'Tìm số phòng, tầng, loại phòng...',
                        hintStyle: const TextStyle(fontSize: 13.5, color: BpColors.textMuted),
                        prefixIcon: const Icon(Icons.search_rounded, size: 20, color: BpColors.textMuted),
                        suffixIcon: (searchController?.text.isNotEmpty ?? false)
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18, color: BpColors.textMuted),
                                onPressed: () {
                                  searchController?.clear();
                                  onSearchChanged?.call('');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: BpColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: BpColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: BpColors.brand, width: 1.5),
                        ),
                      ),
                    ),
                  ),
                if (onStatusFilterChanged != null) ...[
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip('ALL', 'Tất cả'),
                        const SizedBox(width: 8),
                        _buildFilterChip('NEED_CLEAN', 'Cần dọn'),
                        const SizedBox(width: 8),
                        _buildFilterChip('CLEANING', 'Đang dọn'),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String code, String label) {
    final isSelected = selectedStatusFilter == code;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: isSelected ? Colors.white : BpColors.textDark,
        ),
      ),
      selected: isSelected,
      selectedColor: BpColors.brand,
      backgroundColor: Colors.white,
      side: BorderSide(color: isSelected ? BpColors.brand : BpColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      visualDensity: VisualDensity.compact,
      showCheckmark: false,
      onSelected: (_) => onStatusFilterChanged?.call(code),
    );
  }
}
