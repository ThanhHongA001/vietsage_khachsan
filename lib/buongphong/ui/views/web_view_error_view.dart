import 'package:flutter/material.dart';

import 'theme/bp_colors.dart';

class WebViewErrorView extends StatelessWidget {
  final VoidCallback onRetryClick;

  const WebViewErrorView({
    super.key,
    required this.onRetryClick,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: BpColors.surface,
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline_rounded, color: BpColors.danger, size: 48),
          const SizedBox(height: 12),
          const Text(
            'Không thể tải trang web',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: BpColors.textDark),
          ),
          const SizedBox(height: 6),
          const Text(
            'Vui lòng kiểm tra lại kết nối mạng và thử lại.',
            style: TextStyle(fontSize: 13.5, color: BpColors.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onRetryClick,
            style: ElevatedButton.styleFrom(
              backgroundColor: BpColors.brand,
              foregroundColor: Colors.white,
            ),
            child: const Text('Tải lại'),
          ),
        ],
      ),
    );
  }
}
