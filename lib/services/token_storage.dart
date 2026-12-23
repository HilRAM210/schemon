/// Penyimpanan token & profil di secure storage (persist setelah app ditutup).
library;

import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/enums.dart';
import '../models/user.dart';

class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _kAccessToken = 'access_token';
  static const _kRefreshToken = 'refresh_token';
  static const _kUser = 'user_json';
  static const _kTheme = 'theme_pref';
  static const _kThemePending = 'theme_pending';
  static const _kPendingLogout = 'pending_logout_refresh_token';

  final FlutterSecureStorage _storage;

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: _kAccessToken, value: accessToken);
    await _storage.write(key: _kRefreshToken, value: refreshToken);
  }

  Future<String?> readAccessToken() => _storage.read(key: _kAccessToken);

  Future<String?> readRefreshToken() => _storage.read(key: _kRefreshToken);

  Future<void> saveUser(User user) =>
      _storage.write(key: _kUser, value: jsonEncode(user.toJson()));

  Future<User?> readUser() async {
    final raw = await _storage.read(key: _kUser);
    if (raw == null || raw.isEmpty) return null;
    return User.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveTheme(ThemePref pref) =>
      _storage.write(key: _kTheme, value: pref.wire);

  Future<ThemePref?> readTheme() async {
    final raw = await _storage.read(key: _kTheme);
    if (raw == null || raw.isEmpty) return null;
    for (final pref in ThemePref.values) {
      if (pref.wire == raw) return pref;
    }
    return null;
  }

  /// Tema lokal berubah saat offline dan belum tersinkron ke server.
  Future<bool> readThemePending() async =>
      await _storage.read(key: _kThemePending) == '1';

  Future<void> saveThemePending(bool pending) =>
      _storage.write(key: _kThemePending, value: pending ? '1' : '0');

  Future<void> clearThemePending() => _storage.delete(key: _kThemePending);

  /// Refresh token lama yang belum sempat dicabut di server saat logout
  /// offline; di-retry saat aplikasi online lagi.
  Future<String?> readPendingLogoutToken() =>
      _storage.read(key: _kPendingLogout);

  Future<void> savePendingLogoutToken(String refreshToken) =>
      _storage.write(key: _kPendingLogout, value: refreshToken);

  Future<void> clearPendingLogoutToken() =>
      _storage.delete(key: _kPendingLogout);

  /// Hapus token & profil; preferensi tema perangkat dan pending logout
  /// dipertahankan agar tetap diingat / bisa dibersihkan saat online.
  Future<void> clear() async {
    final theme = await readTheme();
    final pendingLogout = await readPendingLogoutToken();
    await _storage.deleteAll();
    if (theme != null) await saveTheme(theme);
    if (pendingLogout != null && pendingLogout.isNotEmpty) {
      await savePendingLogoutToken(pendingLogout);
    }
  }
}
