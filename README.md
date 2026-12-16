# Schemon Mobile

Aplikasi mobile Flutter (Android) untuk pencatat keuangan berbasis jadwal
berulang: tagihan, langganan, cicilan, dan gaji. Terhubung ke **Schemon API**
(REST) dengan login Google, penyimpanan lokal SQLite, dan push notification.

## Kebutuhan

- Flutter SDK (Dart 3.13+)
- Android: minSdk 23+, perangkat/emulator dengan Google Play Services (untuk login Google)
- Akses ke proyek Google Cloud `schemon-517412` (mendaftarkan SHA-1 perangkat)

## Menjalankan

```bash
flutter pub get
flutter run
```

## Pengujian

```bash
flutter test
```

## Build

```bash
flutter build apk --debug     # pengembangan
flutter build apk --release  # rilis (membutuhkan android/key.properties)
```

## Dependensi utama

| Package | Kegunaan |
|---|---|
| `get` | State management, binding, dan route |
| `dio` | Klien HTTP + interceptor refresh token |
| `google_sign_in` | Login Google (ID token) |
| `flutter_secure_storage` | Penyimpanan token aman |
| `sqflite` | Cache offline SQLite |
| `intl`, `google_fonts` | Format angka/tanggal, font Plus Jakarta Sans |
| `cached_network_image` | Avatar dari URL |
| `file_picker`, `share_plus` | Cadangkan dan pulihkan data |
| `flutter_local_notifications` | Notifikasi di foreground dan banner |

Catatan: `google_fonts` dipin ke versi `8.x` karena versi 9 memakai
`TextTheme` dari package terpisah yang tidak kompatibel dengan Flutter standar.

## Struktur kode

| Folder | Isi |
|---|---|
| `lib/app/` | Entry point, `GetMaterialApp`, route, theme |
| `lib/models/` | Model data + `fromJson`/`toJson` sesuai kontrak API |
| `lib/services/` | Klien API (dio), interceptor token, autentikasi Google, SQLite |
| `lib/controllers/` | Controller GetX (state + logika bisnis) |
| `lib/views/` | Layar dan widget tampilan |
| `lib/utils/` | Konstanta, format, helper tanggal & JSON |

Pemisahan mengikuti pola model / controller / view / service. Widget tampilan
tidak memuat logika bisnis.

## Arsitektur singkat

- **State management:** GetX (controller, binding, route).
- **API:** semua request melewati satu klien dio dengan envelope
  `{data}` / `{error: {code, message, details}}`; pesan error berbahasa
  Indonesia langsung ditampilkan ke pengguna.
- **Autentikasi:** Google Sign-In (ID token) → access token JWT 15 menit +
  refresh token rotasi 30 hari. Refresh otomatis (single-flight) saat token
  kedaluwarsa; token disimpan di secure storage sehingga sesi bertahan setelah
  aplikasi ditutup.
- **Penyimpanan lokal:** SQLite (sqflite) sebagai cache offline.
- **Fitur perangkat:** push notification FCM berbasis FID (registrasi device ke
  API) dengan render notifikasi dan banner saat foreground; pengingat jadwal
  dikirim server terbatch 07:00 sesuai zona waktu user.
- **Tema:** terang / gelap / sistem, mengikuti preferensi pengguna di akun.

## Konfigurasi

| Nilai | Lokasi |
|---|---|
| Base URL API | `lib/utils/constants.dart` (`kBaseUrl`) |
| Web client ID Google (audience ID token) | `lib/utils/constants.dart` (`kGoogleServerClientId`) |
| Package Android | `com.schemon.app` (`android/app/build.gradle.kts`) |
| Signing rilis | `android/key.properties` (tidak disimpan di git) |

Catatan: `kGoogleServerClientId` harus web client OAuth dari proyek Google Cloud
`schemon-517412`. Jangan diganti dengan client ID dari `google-services.json`,
karena proyek FCM berbeda dengan proyek OAuth, dan server memvalidasi audience
ID token.
