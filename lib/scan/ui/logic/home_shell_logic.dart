import 'package:flutter/material.dart';

import '../views/home_shell_view.dart';
import 'scanner_logic.dart';

class ScanHomeShell extends StatefulWidget {
  const ScanHomeShell({super.key, this.onLogout});

  final VoidCallback? onLogout;

  @override
  State<ScanHomeShell> createState() => _ScanHomeShellState();
}

class _ScanHomeShellState extends State<ScanHomeShell> {
  @override
  Widget build(BuildContext context) {
    return HomeShellView(
      selectedIndex: 0,
      totalCount: 0,
      showBottomNavigation: false,
      onDestinationSelected: (_) {},
      pages: [
        ScannerScreen(
          isActive: true,
          onRecordSaved: () {},
          onLogout: widget.onLogout,
        ),
      ],
    );
  }
}
