enum HistoryFilter {
  all('Tất cả loại'),
  cccd('CCCD / VNeID'),
  passport('Hộ chiếu'),
  barcode('Mã vạch / QR');

  const HistoryFilter(this.label);
  final String label;
}

enum HistoryStatusFilter {
  all('Tất cả'),
  success('Thành công'),
  duplicate('Trùng'),
  failed('Thất bại');

  const HistoryStatusFilter(this.label);
  final String label;
}

enum HistoryDateMode { all, day, month, year }

/// Immutable date filter supporting All / specific Day / specific Month / Year.
class HistoryDateFilter {
  const HistoryDateFilter.all()
      : mode = HistoryDateMode.all,
        year = 0,
        month = 1,
        day = 1;

  const HistoryDateFilter.day(this.year, this.month, this.day)
      : mode = HistoryDateMode.day;

  const HistoryDateFilter.month(this.year, this.month)
      : mode = HistoryDateMode.month,
        day = 1;

  const HistoryDateFilter.year(this.year)
      : mode = HistoryDateMode.year,
        month = 1,
        day = 1;

  final HistoryDateMode mode;
  final int year;
  final int month;
  final int day;

  bool get isFiltered => mode != HistoryDateMode.all;

  /// Returns `[fromDate, toDateExclusive)` bounds for SQLite range filtering.
  (DateTime?, DateTime?) resolveBounds() {
    switch (mode) {
      case HistoryDateMode.all:
        return (null, null);
      case HistoryDateMode.day:
        final start = DateTime(year, month, day);
        return (start, start.add(const Duration(days: 1)));
      case HistoryDateMode.month:
        final start = DateTime(year, month, 1);
        final end = DateTime(year, month + 1, 1);
        return (start, end);
      case HistoryDateMode.year:
        final start = DateTime(year, 1, 1);
        final end = DateTime(year + 1, 1, 1);
        return (start, end);
    }
  }

  String get buttonLabel {
    switch (mode) {
      case HistoryDateMode.all:
        return 'Ngày / Tháng / Năm';
      case HistoryDateMode.day:
        final dd = day.toString().padLeft(2, '0');
        final mm = month.toString().padLeft(2, '0');
        return '$dd/$mm/$year';
      case HistoryDateMode.month:
        final mm = month.toString().padLeft(2, '0');
        return 'Tháng $mm/$year';
      case HistoryDateMode.year:
        return 'Năm $year';
    }
  }

  String get periodDescription {
    switch (mode) {
      case HistoryDateMode.all:
        return 'tất cả thời gian';
      case HistoryDateMode.day:
        return 'ngày $buttonLabel';
      case HistoryDateMode.month:
        return 'tháng ${month.toString().padLeft(2, '0')}/$year';
      case HistoryDateMode.year:
        return 'năm $year';
    }
  }

  static int daysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }
}
