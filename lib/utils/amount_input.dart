/// Format dan parsing nominal untuk field input (Rp tanpa desimal, USD dua
/// desimal dengan koma).
library;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/enums.dart';

/// Format nominal awal untuk field input; nominal nol menjadi string kosong.
String formatAmountInput(double amount, Currency currency) {
  if (amount <= 0) return '';
  return currency == Currency.idr
      ? NumberFormat.decimalPattern('id_ID').format(amount.round())
      : amount.toStringAsFixed(2).replaceAll('.', ',');
}

/// Baca input nominal: IDR membuang pemisah ribuan, USD memakai koma desimal.
double parseAmountInput(String text, Currency currency) {
  final raw = text.trim();
  if (raw.isEmpty) return 0;
  return currency == Currency.idr
      ? (double.tryParse(raw.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
      : (double.tryParse(raw.replaceAll(',', '.')) ?? 0);
}

/// Ubah teks nominal dari format [from] ke format [to] tanpa mengubah nilai:
/// `10.000` (IDR) menjadi `10000,00` (USD), dan sebaliknya kembali `10.000`.
String convertAmountInput(String text, Currency from, Currency to) {
  if (from == to) return text;
  return formatAmountInput(parseAmountInput(text, from), to);
}

/// Input IDR: hanya angka, maksimal 12 digit, diformat dengan pemisah ribuan.
class ThousandsInputFormatter extends TextInputFormatter {
  final NumberFormat _format = NumberFormat.decimalPattern('id_ID');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return newValue.copyWith(text: '');
    }
    final capped = digits.length > 12 ? digits.substring(0, 12) : digits;
    final formatted = _format.format(int.parse(capped));
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Input USD: angka maksimal 9 digit dan dua digit desimal (koma atau titik).
class DecimalInputFormatter extends TextInputFormatter {
  static final _pattern = RegExp(r'^\d{0,9}(?:[.,]\d{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return _pattern.hasMatch(newValue.text) ? newValue : oldValue;
  }
}
