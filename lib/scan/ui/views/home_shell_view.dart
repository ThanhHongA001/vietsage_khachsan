import 'package:flutter/material.dart';

class HomeShellView extends StatelessWidget {
  const HomeShellView({
    super.key,
    required this.selectedIndex,
    required this.totalCount,
    required this.pages,
    required this.onDestinationSelected,
    this.showBottomNavigation = false,
  });

  final int selectedIndex;
  final int totalCount;
  final List<Widget> pages;
  final ValueChanged<int> onDestinationSelected;
  final bool showBottomNavigation;

  @override
  Widget build(BuildContext context) {
    final hasMultipleTabs = showBottomNavigation && pages.length >= 2;

    return Scaffold(
      body: IndexedStack(
        index: hasMultipleTabs ? selectedIndex : 0,
        children: pages,
      ),
      bottomNavigationBar: hasMultipleTabs
          ? NavigationBar(
              selectedIndex: selectedIndex,
              onDestinationSelected: onDestinationSelected,
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.qr_code_scanner_outlined),
                  selectedIcon: Icon(Icons.qr_code_scanner_rounded),
                  label: 'Quét ngay',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: totalCount > 0,
                    label: Text('$totalCount'),
                    child: const Icon(Icons.history_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: totalCount > 0,
                    label: Text('$totalCount'),
                    child: const Icon(Icons.history_rounded),
                  ),
                  label: 'Lịch sử',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.burst_mode_outlined),
                  selectedIcon: Icon(Icons.burst_mode_rounded),
                  label: 'Quét loạt ảnh',
                ),
              ],
            )
          : null,
    );
  }
}
