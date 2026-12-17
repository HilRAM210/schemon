import 'package:flutter_test/flutter_test.dart';
import 'package:schemon/models/enums.dart';
import 'package:schemon/utils/amount_input.dart';

void main() {
  group('formatAmountInput', () {
    test('IDR memakai pemisah ribuan dan nol menjadi kosong', () {
      expect(formatAmountInput(1250000, Currency.idr), '1.250.000');
      expect(formatAmountInput(0, Currency.idr), '');
    });

    test('USD memakai dua desimal dengan koma', () {
      expect(formatAmountInput(20, Currency.usd), '20,00');
      expect(formatAmountInput(1250.5, Currency.usd), '1250,50');
      expect(formatAmountInput(0, Currency.usd), '');
    });
  });

  group('parseAmountInput', () {
    test('IDR membuang pemisah ribuan', () {
      expect(parseAmountInput('1.250.000', Currency.idr), 1250000);
      expect(parseAmountInput('', Currency.idr), 0);
    });

    test('USD membaca koma sebagai desimal', () {
      expect(parseAmountInput('20,50', Currency.usd), 20.5);
      expect(parseAmountInput('1.250,75', Currency.usd), 0);
    });
  });

  group('convertAmountInput', () {
    test('IDR ke USD mempertahankan nilai dan memformat desimal koma', () {
      expect(
        convertAmountInput('10.000', Currency.idr, Currency.usd),
        '10000,00',
      );
      expect(
        convertAmountInput('1.250.000', Currency.idr, Currency.usd),
        '1250000,00',
      );
    });

    test('USD ke IDR kembali memakai pemisah ribuan', () {
      expect(
        convertAmountInput('10000,00', Currency.usd, Currency.idr),
        '10.000',
      );
      expect(convertAmountInput('20,50', Currency.usd, Currency.idr), '21');
    });

    test('kurs sama atau teks kosong tidak mengubah isi', () {
      expect(
        convertAmountInput('10.000', Currency.idr, Currency.idr),
        '10.000',
      );
      expect(convertAmountInput('', Currency.idr, Currency.usd), '');
    });
  });

  group('formatter input', () {
    test('ThousandsInputFormatter memformat ribuan dan membatasi 12 digit', () {
      final formatter = ThousandsInputFormatter();
      final result = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '1250000'),
      );
      expect(result.text, '1.250.000');

      final capped = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '123456789012345'),
      );
      expect(capped.text, '123.456.789.012');
    });

    test('DecimalInputFormatter menerima dua desimal dan menolak lainnya', () {
      final formatter = DecimalInputFormatter();
      const oldValue = TextEditingValue(text: '12,5');
      final valid = formatter.formatEditUpdate(
        oldValue,
        const TextEditingValue(text: '12,50'),
      );
      expect(valid.text, '12,50');

      final invalid = formatter.formatEditUpdate(
        oldValue,
        const TextEditingValue(text: '12,505'),
      );
      expect(invalid.text, '12,5');
    });
  });
}
