/// Klien HTTP ke Schemon API: membungkus envelope `{data}` / `{error}`.
library;

import 'dart:convert';

import 'package:dio/dio.dart';

import '../models/api_error.dart';
import '../utils/constants.dart';
import 'api_cache.dart';
import 'auth_interceptor.dart';
import 'token_storage.dart';

class ApiClient {
  ApiClient(
    TokenStorage tokenStorage, {
    Dio? dio,
    this.cache,
    this.onConnectivityChanged,
  }) : dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: kBaseUrl,
               contentType: Headers.jsonContentType,
               validateStatus: (status) =>
                   status != null && status >= 200 && status < 300,
             ),
           ) {
    this.dio.interceptors.add(
      AuthInterceptor(
        tokenStorage,
        baseUrl: kBaseUrl,
        onSessionExpired: () => onSessionExpired?.call(),
      ),
    );
  }

  final Dio dio;

  /// Cache respons GET (mode offline); opsional agar mudah diganti di test.
  final ApiCache? cache;

  /// Pelapor status koneksi: `true` bila koneksi baru saja berhasil, `false`
  /// bila request gagal karena jaringan.
  final void Function(bool online)? onConnectivityChanged;

  /// Dipanggil saat refresh token gagal, dipakai controller untuk paksa logout.
  void Function()? onSessionExpired;

  /// GET dengan cache: respons sukses disimpan per `path+query`; bila gagal
  /// karena jaringan dan ada cache, payload cache dikembalikan.
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    final key = _cacheKey(path, query);
    try {
      final data = await _send(() => dio.get(path, queryParameters: query));
      if (cache != null) {
        try {
          await cache!.write(key, jsonEncode(data));
        } catch (_) {
          // Cache pelengkap; gagal menyimpan tidak menggagalkan data.
        }
      }
      return data;
    } on ApiException catch (error) {
      if (cache != null && error.isNetworkError) {
        final cached = await _readCache(key);
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

  String _cacheKey(String path, Map<String, dynamic>? query) {
    if (query == null || query.isEmpty) return 'GET $path';
    final entries = query.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final qs = entries.map((e) => '${e.key}=${e.value}').join('&');
    return 'GET $path?$qs';
  }

  Future<dynamic> _readCache(String key) async {
    try {
      final payload = await cache!.read(key);
      if (payload == null) return null;
      return jsonDecode(payload);
    } catch (_) {
      return null;
    }
  }

  Future<dynamic> post(String path, {Object? body}) =>
      _send(() => dio.post(path, data: body));

  Future<dynamic> patch(String path, {Object? body}) =>
      _send(() => dio.patch(path, data: body));

  Future<dynamic> delete(String path, {Object? body}) =>
      _send(() => dio.delete(path, data: body));

  Future<dynamic> _send(Future<Response<dynamic>> Function() request) async {
    try {
      final response = await request();
      onConnectivityChanged?.call(true);
      return _unwrap(response.data);
    } on DioException catch (e) {
      final error = _toApiException(e);
      onConnectivityChanged?.call(!error.isNetworkError);
      throw error;
    }
  }

  dynamic _unwrap(dynamic body) {
    if (body is Map && body.containsKey('data')) return body['data'];
    return body;
  }

  /// Menerjemahkan kegagalan HTTP/jaringan menjadi [ApiException] dengan pesan
  /// yang siap ditampilkan: pesan error API (Bahasa Indonesia) bila ada,
  /// pesan koneksi untuk gangguan jaringan, sisanya pesan umum.
  ApiException _toApiException(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['error'] is Map) {
      final error = data['error'] as Map;
      final details = error['details'];
      return ApiException(
        code: error['code']?.toString() ?? 'UNKNOWN',
        message:
            error['message']?.toString() ?? 'Terjadi kesalahan. Coba lagi.',
        details: details is List
            ? details
                  .map(
                    (d) => ApiErrorDetail.fromJson(d as Map<String, dynamic>),
                  )
                  .toList()
            : null,
        statusCode: e.response?.statusCode,
      );
    }

    final networkTypes = {
      DioExceptionType.connectionTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.receiveTimeout,
      DioExceptionType.connectionError,
    };
    if (networkTypes.contains(e.type)) {
      return const ApiException(
        code: 'NETWORK_ERROR',
        message: 'Tidak ada koneksi. Coba lagi setelah tersambung.',
      );
    }

    return ApiException(
      code: 'UNKNOWN',
      message: 'Terjadi kesalahan. Coba lagi.',
      statusCode: e.response?.statusCode,
    );
  }
}
