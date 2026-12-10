import 'package:flutter/material.dart';

class BatchScanBottomBarView extends StatelessWidget {
  const BatchScanBottomBarView({
    super.key,
    required this.exportableCount,
    required this.unsavedCount,
    required this.isSaving,
    required this.isExporting,
    required this.canPushToPc,
    required this.onSaveAll,
    required this.onExportExcel,
    required this.onPushToPc,
    required this.onExportCsv,
    required this.onCopyAll,
    required this.onPickNewBatch,
  });

  final int exportableCount;
  final int unsavedCount;
  final bool isSaving;
  final bool isExporting;
  final bool canPushToPc;
  final VoidCallback onSaveAll;
  final VoidCallback onExportExcel;
  final VoidCallback onPushToPc;
  final VoidCallback onExportCsv;
  final VoidCallback onCopyAll;
  final VoidCallback onPickNewBatch;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: FilledButton.icon(
              onPressed: isSaving ? null : onSaveAll,
              icon: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      unsavedCount == 0
                          ? Icons.check_circle_rounded
                          : Icons.save_alt_rounded,
                      size: 18,
                    ),
              label: Text(
                unsavedCount == 0
                    ? 'Đã lưu ($exportableCount)'
                    : 'Lưu lịch sử ($unsavedCount)',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 4,
            child: FilledButton.tonalIcon(
              onPressed: isExporting ? null : onExportExcel,
              icon: const Icon(Icons.table_view_rounded, size: 18),
              label: Text(
                'Excel ($exportableCount)',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: 4),
          PopupMenuButton<String>(
            tooltip: 'Tùy chọn xuất khác',
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (value) {
              if (value == 'push_pc') onPushToPc();
              if (value == 'csv') onExportCsv();
              if (value == 'copy') onCopyAll();
              if (value == 'pick_new') onPickNewBatch();
            },
            itemBuilder: (_) => [
              if (canPushToPc)
                const PopupMenuItem(
                  value: 'push_pc',
                  child: ListTile(
                    leading: Icon(
                      Icons.send_to_mobile_rounded,
                      color: Color(0xFF0F766E),
                    ),
                    title: Text('Đẩy cả đoàn lên Box Check-in PC'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              const PopupMenuItem(
                value: 'csv',
                child: ListTile(
                  leading: Icon(
                    Icons.description_outlined,
                    color: Color(0xFF0369A1),
                  ),
                  title: Text('Xuất file CSV (UTF-8)'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'copy',
                child: ListTile(
                  leading: Icon(
                    Icons.copy_all_rounded,
                    color: Color(0xFF0F766E),
                  ),
                  title: Text('Copy toàn bộ danh sách'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'pick_new',
                child: ListTile(
                  leading: Icon(
                    Icons.photo_library_outlined,
                    color: Color(0xFF475569),
                  ),
                  title: Text('Chọn lô ảnh mới'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
