import 'package:flutter/material.dart';

class ScanResultFieldItem {
  const ScanResultFieldItem({
    required this.label,
    required this.value,
    required this.icon,
    this.bold = false,
    this.onEdit,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool bold;
  final ValueChanged<String>? onEdit;
}

class ScanResultFieldItemView extends StatelessWidget {
  const ScanResultFieldItemView({
    super.key,
    required this.item,
    required this.accent,
    required this.onCopy,
  });

  final ScanResultFieldItem item;
  final Color accent;
  final VoidCallback onCopy;

  Future<void> _edit(BuildContext context, ValueChanged<String> onEdit) async {
    var draft = item.value;
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item.label),
        content: TextFormField(
          initialValue: draft,
          autofocus: true,
          onChanged: (value) => draft = value,
          onFieldSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, draft.trim()),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (context.mounted && result != null && result != item.value) {
      onEdit(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasValue = item.value.trim().isNotEmpty;
    final onEdit = item.onEdit;
    final displayValue = hasValue ? item.value.trim() : '—';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(item.icon, size: 18, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  displayValue,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: item.bold ? FontWeight.w700 : FontWeight.w600,
                    color: hasValue
                        ? const Color(0xFF0F172A)
                        : const Color(0xFF94A3B8),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          if (onEdit != null)
            IconButton(
              tooltip: 'Sửa ${item.label}',
              visualDensity: VisualDensity.compact,
              onPressed: () => _edit(context, onEdit),
              icon: const Icon(Icons.edit_outlined, size: 18),
            ),
          if (hasValue)
            IconButton(
              tooltip: 'Copy ${item.label}',
              visualDensity: VisualDensity.compact,
              onPressed: onCopy,
              icon: Icon(
                Icons.content_copy_rounded,
                size: 18,
                color: Colors.blueGrey.shade500,
              ),
            ),
        ],
      ),
    );
  }
}
