import 'package:flutter/material.dart';

import '../../api/model/auth_session.dart';

class AccountHotelSelectorView extends StatelessWidget {
  const AccountHotelSelectorView({
    super.key,
    required this.hotels,
    required this.effectiveHotelId,
    required this.selectedHotel,
    required this.onSelectHotel,
  });

  final List<HotelInfo> hotels;
  final String? effectiveHotelId;
  final HotelInfo? selectedHotel;
  final ValueChanged<String> onSelectHotel;

  @override
  Widget build(BuildContext context) {
    const brandTeal = Color(0xFF0F766E);

    if (hotels.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.amber.shade50,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          'Tài khoản chưa có khách sạn nào được cấp quyền quét.',
          style: TextStyle(
            fontSize: 13,
            color: Colors.amber.shade900,
          ),
        ),
      );
    }

    if (hotels.length == 1) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.apartment_rounded,
              size: 20,
              color: brandTeal,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                selectedHotel != null
                    ? (selectedHotel!.code.isNotEmpty
                        ? '${selectedHotel!.name} (${selectedHotel!.code})'
                        : selectedHotel!.name)
                    : '',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          for (int i = 0; i < hotels.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: Color(0xFFE2E8F0)),
            ListTile(
              dense: true,
              leading: Icon(
                hotels[i].id == effectiveHotelId
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: hotels[i].id == effectiveHotelId
                    ? brandTeal
                    : Colors.blueGrey.shade400,
                size: 20,
              ),
              title: Text(
                hotels[i].name,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              subtitle:
                  hotels[i].code.isNotEmpty ? Text(hotels[i].code) : null,
              onTap: () => onSelectHotel(hotels[i].id),
            ),
          ],
        ],
      ),
    );
  }
}
