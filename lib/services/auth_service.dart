/// Alur autentikasi Google: ID token Google → sesi Schemon API.
library;

import 'package:google_sign_in/google_sign_in.dart';

import '../models/api_error.dart';
import '../models/auth_result.dart';
import '../models/user.dart';
import '../utils/constants.dart';
import 'api_client.dart';
import 'token_storage.dart';

class AuthService {
  AuthService(this._api, this._tokenStorage);

  final ApiClient _api;
  final TokenStorage _tokenStorage;
  bool _googleInitialized = false;

  Future<void> _initGoogle() async {
    if (_googleInitialized) return;
    // serverClientId wajib web client OAuth; lihat kGoogleServerClientId.
    await GoogleSignIn.instance.initialize(
      serverClientId: kGoogleServerClientId,
    );
    _googleInitialized = true;
  }

  Future<User> signInWithGoogle() async {
    await _initGoogle();

    final GoogleSignInAccount account;
    try {
      account = await GoogleSignIn.instance.authenticate();
    } on GoogleSignInException catch (e) {
      throw ApiException(
        code: 'AUTH_GOOGLE_INVALID',
        message: _googleErrorMessage(e),
      );
    }

    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw const ApiException(
        code: 'AUTH_GOOGLE_INVALID',
        message: 'Gagal mendapatkan token Google. Coba lagi.',
      );
    }

    final data = await _api.post('/v1/auth/google', body: {'idToken': idToken});
    final authResult = AuthResult.fromJson(data as Map<String, dynamic>);
    await _tokenStorage.saveTokens(
      accessToken: authResult.accessToken,
      refreshToken: authResult.refreshToken,
    );
    await _tokenStorage.saveUser(authResult.user);
    return authResult.user;
  }

  Future<User> fetchMe() async {
    final data = await _api.get('/v1/auth/me');
    final user = User.fromJson((data as Map)['user'] as Map<String, dynamic>);
    await _tokenStorage.saveUser(user);
    return user;
  }

  Future<void> logout() async {
    final refreshToken = await _tokenStorage.readRefreshToken();
    try {
      if (refreshToken != null) {
        await _api.post(
          '/v1/auth/logout',
          body: {'refreshToken': refreshToken},
        );
      }
    } on ApiException catch (error) {
      // Logout lokal selalu berhasil; bila jaringan putus simpan token lama
      // untuk dicabut saat aplikasi online lagi.
      if (error.isNetworkError && refreshToken != null) {
        await _tokenStorage.savePendingLogoutToken(refreshToken);
      }
    }
    try {
      if (_googleInitialized) await GoogleSignIn.instance.signOut();
    } on GoogleSignInException {
      // Gagal memutus sesi Google tidak menghalangi logout lokal.
    }
    await _tokenStorage.clear();
  }

  /// Cabut sesi lama yang tertunda karena logout saat offline. Diam saja
  /// bila masih offline; token yang sudah ditolak server dibuang.
  Future<void> retryPendingLogout() async {
    final token = await _tokenStorage.readPendingLogoutToken();
    if (token == null || token.isEmpty) return;
    try {
      await _api.post('/v1/auth/logout', body: {'refreshToken': token});
      await _tokenStorage.clearPendingLogoutToken();
    } on ApiException catch (error) {
      if (!error.isNetworkError) {
        await _tokenStorage.clearPendingLogoutToken();
      }
    } catch (_) {
      // Coba lagi pada kesempatan berikutnya.
    }
  }

  String _googleErrorMessage(GoogleSignInException e) {
    switch (e.code) {
      case GoogleSignInExceptionCode.canceled:
        return 'Login dibatalkan.';
      case GoogleSignInExceptionCode.uiUnavailable:
        return 'Layar login belum siap. Coba lagi sebentar.';
      case GoogleSignInExceptionCode.clientConfigurationError:
      case GoogleSignInExceptionCode.providerConfigurationError:
        return 'Konfigurasi login Google bermasalah. Hubungi pengembang.';
      default:
        return 'Login Google gagal. Coba lagi.';
    }
  }
}
