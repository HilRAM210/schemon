/// Menyisipkan Bearer token dan me-refresh access token secara otomatis.
///
/// Refresh token bersifat rotasi (sekali pakai) sehingga proses refresh
/// di-single-flight: banyak request 401 bersamaan hanya memicu satu call
/// refresh. Bila refresh gagal, token dibersihkan dan [onSessionExpired]
/// dipanggil untuk memaksa kembali ke layar login.
library;

import 'package:dio/dio.dart';

import 'token_storage.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(
    this._tokenStorage, {
    required String baseUrl,
    this.onSessionExpired,
  }) : _refreshDio = Dio(BaseOptions(baseUrl: baseUrl));

  final TokenStorage _tokenStorage;
  final Dio _refreshDio;
  final void Function()? onSessionExpired;

  Future<bool?>? _refreshing;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _tokenStorage.readAccessToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final isAuthFailure = err.response?.statusCode == 401;
    final alreadyRetried = err.requestOptions.extra['authRetry'] == true;

    if (isAuthFailure && !alreadyRetried) {
      final refreshed = await _refresh();
      if (refreshed == true) {
        final options = err.requestOptions;
        options.extra['authRetry'] = true;
        // Ganti header dengan access token hasil refresh sebelum mencoba ulang.
        final token = await _tokenStorage.readAccessToken();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        try {
          final response = await _refreshDio.fetch<dynamic>(options);
          return handler.resolve(response);
        } on DioException catch (retryError) {
          return handler.next(retryError);
        }
      }
      // `false` = refresh token ditolak → sesi berakhir. `null` = gangguan
      // jaringan saat refresh → jangan logout, teruskan error aslinya.
      if (refreshed == false) {
        onSessionExpired?.call();
      }
    }
    handler.next(err);
  }

  Future<bool?> _refresh() {
    return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  }

  Future<bool?> _doRefresh() async {
    final refreshToken = await _tokenStorage.readRefreshToken();
    if (refreshToken == null) return false;

    try {
      final response = await _refreshDio.post<dynamic>(
        '/v1/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      final data = (response.data as Map)['data'] as Map;
      await _tokenStorage.saveTokens(
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
      );
      return true;
    } on DioException catch (e) {
      // Refresh token ditolak API → sesi sudah tidak sah, hapus penyimpanan.
      if (e.response?.statusCode == 401) {
        await _tokenStorage.clear();
        return false;
      }
      return null;
    }
  }
}
