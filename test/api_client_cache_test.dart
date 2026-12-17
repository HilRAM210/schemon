/// Cache respons GET di ApiClient: simpan saat sukses, fallback saat gagal
/// jaringan, dan tidak fallback untuk error HTTP biasa.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schemon/models/api_error.dart';
import 'package:schemon/services/api_cache.dart';
import 'package:schemon/services/api_client.dart';
import 'package:schemon/services/token_storage.dart';

class _MemoryCache implements ApiCache {
  final store = <String, String>{};

  @override
  Future<String?> read(String key) async => store[key];

  @override
  Future<void> write(String key, String payload) async => store[key] = payload;

  @override
  Future<void> clear() async => store.clear();
}

class _StubStorage implements TokenStorage {
  @override
  Future<String?> readAccessToken() async => null;

  @override
  Future<String?> readRefreshToken() async => null;

  @override
  Future<void> clear() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object body, [int status = 200]) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

ApiClient _client(_FakeAdapter adapter, ApiCache cache) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://example.test',
      validateStatus: (status) =>
          status != null && status >= 200 && status < 300,
    ),
  )..httpClientAdapter = adapter;
  return ApiClient(_StubStorage(), dio: dio, cache: cache);
}

void main() {
  test('GET sukses menyimpan respons ke cache dengan kunci terurut', () async {
    final cache = _MemoryCache();
    final adapter = _FakeAdapter(
      (_) async => _json({
        'data': {
          'items': [1, 2],
        },
      }),
    );
    final client = _client(adapter, cache);

    final data = await client.get('/v1/entries', query: {'b': 2, 'a': 1});

    expect(data, {
      'items': [1, 2],
    });
    expect(
      cache.store['GET /v1/entries?a=1&b=2'],
      jsonEncode({
        'items': [1, 2],
      }),
    );
  });

  test('gagal jaringan memakai cache walau urutan query berbeda', () async {
    final cache = _MemoryCache();
    final adapter = _FakeAdapter(
      (_) async => _json({
        'data': {'ok': true},
      }),
    );
    final client = _client(adapter, cache);
    await client.get('/v1/me', query: {'a': 1, 'b': 2});

    adapter.handler = (options) async => throw DioException(
      requestOptions: options,
      type: DioExceptionType.connectionError,
    );
    final data = await client.get('/v1/me', query: {'b': 2, 'a': 1});

    expect(data, {'ok': true});
  });

  test('gagal jaringan tanpa cache meneruskan ApiException', () async {
    final cache = _MemoryCache();
    final adapter = _FakeAdapter(
      (options) async => throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      ),
    );
    final client = _client(adapter, cache);

    await expectLater(
      client.get('/v1/types'),
      throwsA(
        isA<ApiException>().having((e) => e.isNetworkError, 'isNetwork', true),
      ),
    );
  });

  test('error HTTP tidak memakai cache', () async {
    final cache = _MemoryCache();
    final adapter = _FakeAdapter(
      (_) async => _json({
        'data': {'ok': true},
      }),
    );
    final client = _client(adapter, cache);
    await client.get('/v1/types');

    adapter.handler = (_) async => _json({
      'error': {'code': 'VALIDATION_ERROR', 'message': 'Data tidak valid'},
    }, 400);

    await expectLater(
      client.get('/v1/types'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Data tidak valid',
        ),
      ),
    );
  });
}
