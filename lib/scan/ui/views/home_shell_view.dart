import 'package:flutter/material.dart';

class HomeShellView extends StatelessWidget {
  const HomeShellView({
    super.key,
    required this.selectedIndex,
    required this.totalCount,
    required this.pages,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final int totalCount;
  final List<Widget> pages;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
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
      ),
    );
  }
}
