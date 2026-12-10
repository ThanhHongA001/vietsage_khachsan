import 'package:flutter/material.dart';

import 'theme/bp_colors.dart';

class QrLoadingDialogView extends StatelessWidget {
  final String message;

  const QrLoadingDialogView({
    super.key,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      content: Row(
        children: [
          const CircularProgressIndicator(color: BpColors.brand),
          const SizedBox(width: 18),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}
