/// Validator form dengan pesan persis prototipe.
library;

final RegExp _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

String? validateName(String? value) {
  if (value == null || value.trim().isEmpty) return 'Nama wajib diisi.';
  return null;
}

String? validateTypeName(String? value) {
  if (value == null || value.trim().isEmpty) return 'Nama tipe wajib diisi.';
  return null;
}

/// Nominal wajib diisi kecuali jadwal berjenis Terbuka.
String? validateAmount(String? value, {required bool openMode}) {
  if (openMode) return null;
  if (value == null || value.trim().isEmpty) {
    return 'Nominal wajib diisi, atau pilih jenis Terbuka.';
  }
  return null;
}

String? validateDueDate(DateTime? value) {
  if (value == null) return 'Tanggal jatuh tempo wajib diisi.';
  return null;
}

String? validateEmail(String? value) {
  if (value == null || value.trim().isEmpty) return 'Email wajib diisi.';
  if (!_emailRe.hasMatch(value.trim())) return 'Masukkan email yang valid.';
  return null;
}
