/// Layanan profil, setelan, device notifikasi, dan cadangan data.
library;

import 'dart:convert';

import '../models/backup.dart';
import '../models/inputs.dart';
import '../models/user.dart';
import 'api_client.dart';

class UserWithStats {
  const UserWithStats({required this.user, required this.stats});

  final User user;
  final UserStats stats;

  factory UserWithStats.fromJson(Map<String, dynamic> json) {
    return UserWithStats(
      user: User.fromJson(json['user'] as Map<String, dynamic>),
      stats: UserStats.fromJson(json['stats'] as Map<String, dynamic>),
    );
  }
}

class UserService {
  UserService(this._api);

  final ApiClient _api;

  Future<UserWithStats> fetchMe() async {
    final data = await _api.get('/v1/me');
    return UserWithStats.fromJson(data as Map<String, dynamic>);
  }

  Future<User> update(UpdateMeRequest request) async {
    final data = await _api.patch('/v1/me', body: request.toJson());
    return User.fromJson((data as Map)['user'] as Map<String, dynamic>);
  }

  /// Hapus akun permanen. [confirm] harus "HAPUS" (tanpa peduli huruf besar).
  Future<void> deleteAccount(String confirm) =>
      _api.delete('/v1/me', body: {'confirm': confirm});

  Future<void> registerDevice(RegisterDeviceRequest request) =>
      _api.post('/v1/me/devices', body: request.toJson());

  /// Token FCM mengandung karakter khusus sehingga perlu di-encode di path.
  Future<void> unregisterDevice(String fcmToken) =>
      _api.delete('/v1/me/devices/${Uri.encodeComponent(fcmToken)}');

  Future<Backup> exportData() async {
    final data = await _api.get('/v1/data/export');
    return Backup.fromJson(data as Map<String, dynamic>);
  }

  Future<ImportResult> importData(ImportRequest request) async {
    final data = await _api.post('/v1/data/import', body: request.toJson());
    return ImportResult.fromJson(data as Map<String, dynamic>);
  }

  /// Kembalikan JSON cadangan mentah untuk disimpan ke berkas.
  Future<String> exportDataAsJson() async {
    final backup = await exportData();
    return const JsonEncoder.withIndent('  ').convert(backup.toJson());
  }

  /// Hapus semua jadwal dan riwayat (tipe tetap tersimpan).
  Future<String> clearData() async {
    final data = await _api.post('/v1/data/clear');
    return ((data as Map)['message'] as String?) ?? 'Data dibersihkan.';
  }
}
