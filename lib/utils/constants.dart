/// Konfigurasi pusat aplikasi.
library;

/// Base URL Schemon API (produksi).
const String kBaseUrl = 'https://apischemon.hilram.com';

/// Web client ID yang dipakai sebagai audience ID token Google.
///
/// HARUS di-pass eksplisit ke `google_sign_in` sebagai `serverClientId` dan
/// tidak boleh diambil dari `google-services.json` — project FCM
/// (schemon-18e3b) berbeda dengan project OAuth (schemon-517412), sehingga
/// audience token dari config FCM akan ditolak API.
const String kGoogleServerClientId =
    '485893620908-o45r92ifueojltu8mj7nsqfnljbtmgu5.apps.googleusercontent.com';

const String kAppName = 'Schemon';
const String kAppVersion = '1.0';
