/// Hasil login/refresh token: pasangan token + profil pengguna.
library;

import '../utils/json_helper.dart';
import 'user.dart';

class AuthResult {
  const AuthResult({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresIn,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;

  /// Masa berlaku access token dalam detik (15 menit).
  final int expiresIn;
  final User user;

  factory AuthResult.fromJson(Map<String, dynamic> json) {
    return AuthResult(
      accessToken: asString(json['accessToken']),
      refreshToken: asString(json['refreshToken']),
      expiresIn: asInt(json['expiresIn']),
      user: User.fromJson(json['user'] as Map<String, dynamic>),
    );
  }

  Map<String, dynamic> toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'expiresIn': expiresIn,
    'user': user.toJson(),
  };
}
