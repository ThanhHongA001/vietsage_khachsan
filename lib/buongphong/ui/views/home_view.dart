import 'package:flutter/material.dart';

import '../../api/model/room_model.dart';
import 'home_empty_state_view.dart';
import 'home_filter_bar_view.dart';
import 'home_header_view.dart';
import 'home_task_item_view.dart';
import 'theme/bp_colors.dart';

class HomeView extends StatelessWidget {
  final String hotelName;
  final String staffSubtitle;
  final List<RoomModel> rooms;
  final int totalRoomsCount;
  final bool isLoading;
  final bool isFiltered;
  final String? errorMessage;
  final String selectedStatusFilter;
  final TextEditingController? searchController;
  final ValueChanged<String>? onStatusFilterChanged;
  final ValueChanged<String>? onSearchChanged;
  final Future<void> Function() onRefresh;
  final VoidCallback onProfileClick;
  final VoidCallback onScanQrClick;
  final void Function(RoomModel room) onRoomClick;

  const HomeView({
    super.key,
    required this.hotelName,
    required this.staffSubtitle,
    required this.rooms,
    required this.totalRoomsCount,
    required this.isLoading,
    this.isFiltered = false,
    this.errorMessage,
    this.selectedStatusFilter = 'ALL',
    this.searchController,
    this.onStatusFilterChanged,
    this.onSearchChanged,
    required this.onRefresh,
    required this.onProfileClick,
    required this.onScanQrClick,
    required this.onRoomClick,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BpColors.background,
      body: SafeArea(
        child: Column(
          children: [
            HomeHeaderView(
              hotelName: hotelName,
              staffSubtitle: staffSubtitle,
              onProfileClick: onProfileClick,
              onScanQrClick: onScanQrClick,
            ),
            HomeFilterBarView(
              totalCount: totalRoomsCount,
              selectedStatusFilter: selectedStatusFilter,
              searchController: searchController,
              onStatusFilterChanged: onStatusFilterChanged,
              onSearchChanged: onSearchChanged,
            ),
            if (errorMessage != null && errorMessage!.isNotEmpty)
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: BpColors.urgentLight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFCA5A5)),
                    ),
                    child: Text(
                      errorMessage!,
                      style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: onRefresh,
                color: BpColors.brand,
                child: rooms.isEmpty
                    ? (isLoading
                        ? const Center(
                            child: CircularProgressIndicator(color: BpColors.brand),
                          )
                        : HomeEmptyStateView(isFiltered: isFiltered))
                    : Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 800),
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                            itemCount: rooms.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final room = rooms[index];
                              return HomeTaskItemView(
                                room: room,
                                onTap: () => onRoomClick(room),
                              );
                            },
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
