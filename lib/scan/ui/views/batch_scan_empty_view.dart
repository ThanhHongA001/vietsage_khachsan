import 'package:flutter/material.dart';

class BatchScanEmptyView extends StatelessWidget {
  const BatchScanEmptyView({
    super.key,
    required this.onPickImages,
  });

  final VoidCallback onPickImages;

  @override
  Widget build(BuildContext context) {
    const brandTeal = Color(0xFF0F766E);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: const Color(0xFFCCFBF1),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(
                  Icons.burst_mode_rounded,
                  size: 40,
                  color: brandTeal,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Quét QR hàng loạt từ ảnh',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Chọn nhiều ảnh cùng lúc từ thư viện. Hệ thống sẽ tự động quét CCCD / VNeID, Hộ chiếu & mã QR, tự động lưu vào Lịch sử và đẩy thẳng lên Box Check-in PC.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: Colors.blueGrey.shade600,
                ),
              ),
              const SizedBox(height: 18),
              const Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _CapabilityChip(
                    icon: Icons.qr_code_2_rounded,
                    label: 'Đa QR / ảnh',
                  ),
                  _CapabilityChip(
                    icon: Icons.badge_outlined,
                    label: 'CCCD / VNeID',
                  ),
                  _CapabilityChip(
                    icon: Icons.table_view_rounded,
                    label: 'Xuất Excel / CSV',
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  onPressed: onPickImages,
                  icon: const Icon(Icons.photo_library_rounded),
                  label: const Text(
                    'Chọn danh sách ảnh để quét',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CapabilityChip extends StatelessWidget {
  const _CapabilityChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: const Color(0xFF0F766E)),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }
}
