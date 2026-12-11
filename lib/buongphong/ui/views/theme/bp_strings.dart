class BpStrings {
  BpStrings._();

  static const String appName = 'VietSage';
  static const String defaultHotelName = 'VietSage Hotel';
  static const String defaultHotelId = 'cmsr8ftxx013h01qp1sjkp8s8';
  static const String defaultRoleHousekeeping = 'Nhân viên buồng phòng';
  static const String defaultRoleService = 'Nhân viên phục vụ';

  // Home strings
  static const String roomsToClean = 'Phòng Cần Dọn';
  static const String swipeHint = 'Vuốt để cập nhật';
  static const String scanQr = 'Quét QR';
  static const String allRoomsClean = 'Tất Cả Phòng Đã Sạch Sẽ!';
  static const String allRoomsCleanSub =
      'Hiện tại không có phòng nào cần dọn dẹp.\nKhi có khách trả phòng, chuông thông báo sẽ tự động nổi lên.';
  static const String tapToClaimHint = 'Xem chi tiết ›';
  static const String viewDetail = 'Xem chi tiết';

  // Task detail strings
  static const String backToList = 'Quay lại danh sách';
  static const String startClean = 'Bắt đầu dọn phòng';
  static const String completeClean = 'Đã dọn xong • Kiểm tra Setup';
  static const String completeCleanSimple = 'Đã dọn xong';
  static const String recleanBtn = 'Báo phòng cần dọn dẹp lại';
  static const String cleanDoneTitle = 'Dọn phòng & Setup thành công';
  static const String cleanDoneTitleSimple = 'Hoàn tất dọn phòng';
  static const String cleanDoneMsg = 'Đã hoàn tất dọn phòng và kiểm tra sản phẩm setup!';
  static const String close = 'Đóng';
  static const String setupChecklistTitle = 'Kiểm tra Setup phòng';
  static const String manageSetupProducts = 'Danh sách sản phẩm kiểm tra setup';

  /// Trạng thái chuẩn hóa chỉ hiển thị: 'Cần dọn', 'Đang dọn', 'Đã dọn'
  static String label(String s) {
    final upper = s.toUpperCase();
    if (upper == 'IN_PROGRESS' || upper == 'CLAIMED' || upper == 'CLEANING') {
      return 'Đang dọn';
    }
    if (upper == 'AVAILABLE' || upper == 'COMPLETED' || upper == 'CLEAN') {
      return 'Đã dọn';
    }
    return 'Cần dọn';
  }
}
