import 'package:flutter_test/flutter_test.dart';
import 'package:schemon/utils/validators.dart';

void main() {
  test('validateName', () {
    expect(validateName(null), 'Nama wajib diisi.');
    expect(validateName('   '), 'Nama wajib diisi.');
    expect(validateName('Listrik PLN'), isNull);
  });

  test('validateAmount dengan mode Terbuka selalu lolos', () {
    expect(validateAmount(null, openMode: true), isNull);
    expect(validateAmount(null, openMode: false), isNotNull);
    expect(validateAmount('100000', openMode: false), isNull);
  });

  test('validateDueDate', () {
    expect(validateDueDate(null), 'Tanggal jatuh tempo wajib diisi.');
    expect(validateDueDate(DateTime(2026, 12, 12)), isNull);
  });

  test('validateEmail', () {
    expect(validateEmail('budi'), 'Masukkan email yang valid.');
    expect(validateEmail('budi@contoh.com'), isNull);
  });
}
