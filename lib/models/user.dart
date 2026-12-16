/// Model profil pengguna dan ringkasan statistiknya.
library;

import '../utils/json_helper.dart';
import 'enums.dart';

class User {
  const User({
    required this.id,
    required this.email,
    required this.name,
    required this.pictureUrl,
    required this.nickname,
    required this.theme,
    required this.usdRate,
    required this.defaultRem,
    required this.tz,
    required this.createdAt,
  });

  final String id;
  final String email;
  final String name;
  final String? pictureUrl;
  final String? nickname;
  final ThemePref theme;
  final double usdRate;
  final List<int> defaultRem;
  final String tz;
  final DateTime createdAt;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: asString(json['id']),
      email: asString(json['email']),
      name: asString(json['name']),
      pictureUrl: json['pictureUrl'] as String?,
      nickname: json['nickname'] as String?,
      theme: ThemePref.fromWire(json['theme'] as String?),
      usdRate: asDouble(json['usdRate']),
      defaultRem: asIntList(json['defaultRem']),
      tz: asString(json['tz']),
      createdAt: asDate(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'name': name,
    'pictureUrl': pictureUrl,
    'nickname': nickname,
    'theme': theme.wire,
    'usdRate': usdRate,
    'defaultRem': defaultRem,
    'tz': tz,
    'createdAt': createdAt.toIso8601String(),
  };
}

class UserStats {
  const UserStats({
    required this.activeSchedules,
    required this.types,
    required this.history,
    required this.usdRateUpdatedAt,
  });

  final int activeSchedules;
  final int types;
  final int history;

  /// Waktu terakhir server memperbarui kurs USD (read-only untuk user).
  final DateTime? usdRateUpdatedAt;

  factory UserStats.fromJson(Map<String, dynamic> json) {
    return UserStats(
      activeSchedules: asInt(json['activeSchedules']),
      types: asInt(json['types']),
      history: asInt(json['history']),
      usdRateUpdatedAt: asDateOrNull(json['usdRateUpdatedAt']),
    );
  }

  Map<String, dynamic> toJson() => {
    'activeSchedules': activeSchedules,
    'types': types,
    'history': history,
    'usdRateUpdatedAt': usdRateUpdatedAt?.toIso8601String(),
  };
}
