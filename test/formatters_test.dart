import 'package:flutter_test/flutter_test.dart';
import 'package:schemon/utils/formatters.dart';

void main() {
  test('formatAmount memformat Rupiah tanpa desimal', () {
    final result = formatAmount(1250000, 'IDR').replaceAll('\u00A0', ' ');
    expect(result, 'Rp 1.250.000');
  });

  test('formatAmount memformat USD dengan desimal gaya id-ID', () {
    expect(formatAmount(20, 'USD'), r'$20,00');
    expect(formatAmount(1250, 'USD'), r'$1.250,00');
  });
}
