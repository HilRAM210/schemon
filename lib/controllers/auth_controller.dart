/// State autentikasi aplikasi: cek sesi, login Google, logout.
library;

import 'dart:async';

import 'package:get/get.dart';

import '../app/routes/app_routes.dart';
import '../models/api_error.dart';
import '../models/user.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/token_storage.dart';

enum AuthStatus { checking, authenticated, unauthenticated }

class AuthController extends GetxController {
  AuthController(this._authService, this._tokenStorage, this._api);

  final AuthService _authService;
  final TokenStorage _tokenStorage;
  final ApiClient _api;

  final status = AuthStatus.checking.obs;
  final user = Rxn<User>();
  final isLoading = false.obs;
  String? errorMessage;

  @override
  void onInit() {
    super.onInit();
    _api.onSessionExpired = onSessionExpired;
  }

  /// Dipanggil splash: validasi sesi tersimpan tanpa mengusir user yang sedang
  /// offline (profil terakhir tetap dipakai, sinkronisasi menyusul).
  Future<void> checkSession() async {
    status.value = AuthStatus.checking;
    final hasToken = await _tokenStorage.readRefreshToken() != null;
    if (!hasToken) {
      status.value = AuthStatus.unauthenticated;
      return;
    }

    final cached = await _tokenStorage.readUser();
    user.value = cached;
    try {
      user.value = await _authService.fetchMe();
      status.value = AuthStatus.authenticated;
      unawaited(Get.find<NotificationService>().registerCurrentDevice());
    } on ApiException catch (e) {
      if (e.isNetworkError && cached != null) {
        status.value = AuthStatus.authenticated;
      } else {
        status.value = AuthStatus.unauthenticated;
      }
    }
  }

  Future<bool> signIn() async {
    isLoading.value = true;
    errorMessage = null;
    try {
      user.value = await _authService.signInWithGoogle();
      status.value = AuthStatus.authenticated;
      unawaited(Get.find<NotificationService>().registerCurrentDevice());
      return true;
    } on ApiException catch (e) {
      errorMessage = e.message;
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> signOut() async {
    // Cabut pendaftaran device sebelum token dicabut server.
    await Get.find<NotificationService>().unregisterCurrentDevice();
    await _authService.logout();
    user.value = null;
    status.value = AuthStatus.unauthenticated;
    Get.offAllNamed(AppRoutes.login);
  }

  void onSessionExpired() {
    user.value = null;
    status.value = AuthStatus.unauthenticated;
    Get.offAllNamed(AppRoutes.login);
  }
}
