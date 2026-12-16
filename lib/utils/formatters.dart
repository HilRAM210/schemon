/// Pemformatan nominal dan tanggal untuk tampilan.
library;

import 'package:intl/intl.dart';

final NumberFormat _idrFormat = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);
// Gaya prototipe: simbol dolar dengan angka id-ID, mis. `$1.250,00`.
final NumberFormat _usdFormat = NumberFormat.currency(
  locale: 'id_ID',
  symbol: r'$',
  decimalDigits: 2,
);

/// Format nominal sesuai mata uangnya, mis. `Rp 1.250.000` atau `$1.250,00`.
String formatAmount(num amount, String currency) {
  return currency == 'USD'
      ? _usdFormat.format(amount)
      : _idrFormat.format(amount);
}
