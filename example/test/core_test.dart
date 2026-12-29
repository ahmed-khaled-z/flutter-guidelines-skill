import 'dart:ui';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:example_app/core/auth/secure_token_store.dart';
import 'package:example_app/config/app_helper/app_formats.dart';
import 'package:example_app/main.dart';
import 'package:example_app/core/error/failure.dart';
import 'package:example_app/core/network/api_provider.dart';
import 'package:example_app/injection_container.dart';
import 'package:example_app/features/products/presentation/cubit/products_cubit.dart';
import 'package:example_app/features/products/data/data_sources/remote/products_remote_data_source.dart';
import 'package:example_app/features/products/data/repositories/products_repository_impl.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.status, this.body);
  final int status;
  final Object body;
  Uri? uri;
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    uri = o.uri;
    if (status == 0) {
      throw DioException.connectionError(requestOptions: o, reason: 'x');
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

(ProductsRepositoryImpl, _Adapter) _repo(int status, Object body) {
  final adapter = _Adapter(status, body);
  final dio = ApiProvider.createDio('https://api.example.com')
    ..httpClientAdapter = adapter;
  return (
    ProductsRepositoryImpl(ProductsRemoteDataSource(ApiProvider(dio))),
    adapter,
  );
}

void main() {
  test('service locator resolves the cubit', () async {
    setupServiceLocator(baseUrl: 'https://api.example.com');
    await getIt<ProductsCubit>().close();
    await getIt.reset();
  });

  test('money follows the API scale, not the display digits of intl', () {
    String digits(int minor, String currency, int minorDigits) =>
        AppFormats.money(
          minor,
          currency: currency,
          minorDigits: minorDigits,
          locale: const Locale('en'),
        ).replaceAll(RegExp('[^0-9.]'), '');
    expect(digits(1050, 'EGP', 2), '10.50');
    expect(digits(1050, 'JPY', 0), '1050');
    expect(digits(25000000, 'IQD', 3), '25000.000');
  });

  test('the token store keeps one value and reads it back', () async {
    FlutterSecureStorage.setMockInitialValues({});
    const storage = FlutterSecureStorage();
    const store = SecureTokenStore(storage);
    expect(await store.read(), isNull);
    await store.write((access: 'a', refresh: 'r'));
    expect((await storage.readAll()).length, 1);
    expect(await store.read(), (access: 'a', refresh: 'r'));
    await store.clear();
    expect(await store.read(), isNull);
  });

  test('base url must be https outside debug', () {
    expect(checkBaseUrl('https://a.com', allowHttp: false), 'https://a.com');
    expect(checkBaseUrl('http://localhost:8080', allowHttp: true), isNotEmpty);
    for (final bad in ['', 'http://a.com', 'https://', 'a.com']) {
      expect(() => checkBaseUrl(bad, allowHttp: false), throwsStateError);
    }
  });

  test('query is encoded and parsed into entities', () async {
    final (repo, adapter) = _repo(200, {
      'data': [
        {'id': '1', 'name': 'n', 'price_minor': 1050},
      ],
      'next_cursor': 'c',
    });
    final page = await repo.fetchPage(search: 'a&limit=999');
    expect(adapter.uri!.queryParameters, {
      'limit': '20',
      'search': 'a&limit=999',
    });
    expect(page.items.single.priceMinor, 1050);
    expect(page.nextCursor, 'c');
  });

  test('errors map to typed failures', () async {
    await expectLater(
      _repo(403, {
        'error': {'code': 'forbidden', 'request_id': 'r'},
      }).$1.fetchPage(),
      throwsA(isA<ApiFailure>().having((f) => f.code, 'code', 'forbidden')),
    );
    await expectLater(
      _repo(0, {}).$1.fetchPage(),
      throwsA(isA<NetworkFailure>()),
    );
    await expectLater(
      _repo(200, {'data': 1}).$1.fetchPage(),
      throwsA(isA<UnexpectedFailure>()),
    );
  });
}
