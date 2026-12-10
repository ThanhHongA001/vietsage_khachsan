import 'package:flutter/material.dart';

import '../views/home_shell_view.dart';
import 'batch_scan_logic.dart';
import 'history_logic.dart';
import 'scanner_logic.dart';

class ScanHomeShell extends StatefulWidget {
  const ScanHomeShell({super.key, this.onLogout});

  final VoidCallback? onLogout;

  @override
  State<ScanHomeShell> createState() => _ScanHomeShellState();
}

class _ScanHomeShellState extends State<ScanHomeShell> {
  int _selectedIndex = 0;
  int _historyRefreshTick = 0;
  int _totalCount = 0;

  void _notifyHistoryChanged() {
    setState(() {
      _historyRefreshTick++;
    });
  }

  void _onDestinationSelected(int index) {
    if (index == _selectedIndex) return;
    setState(() {
      _selectedIndex = index;
      if (index == 1) _historyRefreshTick++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return HomeShellView(
      selectedIndex: _selectedIndex,
      totalCount: _totalCount,
      onDestinationSelected: _onDestinationSelected,
      pages: [
        ScannerScreen(
          isActive: _selectedIndex == 0,
          onRecordSaved: _notifyHistoryChanged,
          onLogout: widget.onLogout,
        ),
        HistoryScreen(
          refreshTick: _historyRefreshTick,
          onLogout: widget.onLogout,
          onCountChanged: (count) {
            if (count != _totalCount && mounted) {
              setState(() => _totalCount = count);
            }
          },
        ),
        BatchScanScreen(
          isActive: _selectedIndex == 2,
          onRecordsSaved: _notifyHistoryChanged,
        ),
      ],
    );
  }
}
