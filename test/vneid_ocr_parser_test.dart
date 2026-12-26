import 'package:flutter_test/flutter_test.dart';
import 'package:vietsage_khachsan/scan/api/parsers/vneid_ocr_parser.dart';

void main() {
  test('does not treat place of origin as the name on an older CCCD', () {
    const text = '''
012345678901
Họ và tên:
Quê quán: Xã An Bình
Ngày sinh: 01/01/2000
''';
    expect(VneidOcrParser.parseFromOcrText(text), isNull);
    final corrected = text.replaceFirst(
      'Họ và tên:',
      'Họ và tên: Nguyễn Văn An',
    );
    expect(
      VneidOcrParser.parseFromOcrText(corrected)?.fullName,
      'Nguyễn Văn An',
    );
  });
}
