import 'package:flutter_test/flutter_test.dart';
import 'package:oila_moliya/money.dart';

void main() {
  test('amounts are written the Uzbek way', () {
    expect(formatMinor(1250000, 0), '1\u00A0250\u00A0000');
    expect(formatMinor(1250, 2), '12,50');
    expect(formatMinor(-45000, 0), '−45\u00A0000');
    expect(formatMinor(5, 2, withSign: true), '+0,05');
  });

  test('typed amounts are read into the smallest unit', () {
    expect(parseMinor('1 250 000', 0), 1250000);
    expect(parseMinor('12,5', 2), 1250);
    expect(parseMinor('12.50', 2), 1250);
    expect(parseMinor('-300', 0), -300);
    expect(parseMinor('', 0), 0);
    expect(parseMinor('12,5', 0), isNull);
    expect(parseMinor('abc', 2), isNull);
  });
}
