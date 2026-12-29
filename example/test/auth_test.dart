import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:example_app/core/auth/auth_interceptor.dart';
import 'package:example_app/core/auth/auth_session.dart';
import 'package:example_app/core/error/failure.dart';
import 'package:example_app/core/network/api_provider.dart';

class _Store implements TokenStore {
  Tokens? saved;
  Completer<void>? writeGate;
  bool failClear = false;
  @override
  Future<Tokens?> read() async => saved;
  @override
  Future<void> write(Tokens tokens) async {
    await writeGate?.future;
    saved = tokens;
  }

  @override
  Future<void> clear() async {
    if (failClear) throw StateError('storage');
    saved = null;
  }
}

/// Accepts only [valid] and records every request.
class _Server implements HttpClientAdapter {
  String valid = 'new';
  final requests = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    requests.add(o.copyWith());
    final ok = o.headers['Authorization'] == 'Bearer $valid';
    if (ok && o.path == '/empty') return ResponseBody.fromString('', 204);
    return ResponseBody.fromString(
      jsonEncode(
        ok
            ? {'ok': true}
            : {
                'error': {'code': 'unauthorized'},
              },
      ),
      ok ? 200 : 401,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  const base = 'https://api.example.com';
  const old = (access: 'old', refresh: 'r1');
  const fresh = (access: 'new', refresh: 'r2');
  late _Store store;
  late _Server server;
  late AuthSession session;
  late ApiProvider api;
  late Dio dio;
  late Future<Tokens> Function(String) requestTokens;
  late int refreshes;

  setUp(() async {
    store = _Store();
    server = _Server();
    refreshes = 0;
    requestTokens = (_) async => fresh;
    session = AuthSession(
      store: store,
      requestTokens: (token) {
        refreshes++;
        return requestTokens(token);
      },
    );
    await session.start(old);
    dio = ApiProvider.createDio(base)..httpClientAdapter = server;
    dio.interceptors.add(AuthInterceptor(dio, session, baseUrl: base));
    api = ApiProvider(dio);
  });

  test('concurrent 401s share one refresh and both succeed', () async {
    final results = await Future.wait([api.get('/a'), api.get('/b')]);
    expect(results, everyElement({'ok': true}));
    expect(refreshes, 1);
    expect(store.saved, fresh);
  });

  test('a late 401 reuses the already refreshed token', () async {
    await session.refresh('old');
    expect(await session.refresh('old'), 'new');
    expect(refreshes, 1);
  });

  test('a rejected retry does not loop', () async {
    server.valid = 'never';
    await expectLater(api.get('/a'), throwsA(isA<ApiFailure>()));
    expect(server.requests, hasLength(2));
    expect(refreshes, 1);
  });

  test('the token never goes to another origin', () async {
    for (final url in [
      'https://evil.example.com/a',
      'http://api.example.com/a',
    ]) {
      await expectLater(api.get(url), throwsA(isA<ApiFailure>()));
      expect(
        server.requests.last.headers.containsKey('Authorization'),
        isFalse,
      );
    }
    expect(refreshes, 0);
  });

  test('login 401 without a token does not refresh', () async {
    await session.end();
    await expectLater(api.post('/login'), throwsA(isA<ApiFailure>()));
    expect(refreshes, 0);
  });

  test('logout during a refresh does not bring the session back', () async {
    final gate = Completer<Tokens>();
    requestTokens = (_) => gate.future;
    final request = expectLater(
      api.get('/a'),
      throwsA(isA<SessionExpiredFailure>()),
    );
    await pumpEventQueue();
    expect(refreshes, 1);
    expect(await session.end(), old);
    gate.complete(fresh);
    await request;
    expect(session.accessToken, isNull);
    expect(store.saved, isNull);
    expect(server.requests, hasLength(1));
  });

  test('logout during the token write leaves storage empty', () async {
    store.writeGate = Completer();
    final refresh = expectLater(
      session.refresh('old'),
      throwsA(isA<SessionExpiredFailure>()),
    );
    await pumpEventQueue();
    final end = session.end();
    store.writeGate!.complete();
    await Future.wait([refresh, end]);
    expect(store.saved, isNull);
  });

  test('a new account is not affected by the old refresh', () async {
    final gate = Completer<Tokens>();
    requestTokens = (_) => gate.future;
    final request = expectLater(
      session.refresh('old'),
      throwsA(isA<SessionExpiredFailure>()),
    );
    await session.end();
    const other = (access: 'b', refresh: 'rb');
    await session.start(other);
    gate.complete(fresh);
    await request;
    expect(session.accessToken, 'b');
    expect(store.saved, other);
  });

  test(
    'a network failure keeps the session, a rejected token ends it',
    () async {
      requestTokens = (_) async => throw const NetworkFailure();
      await expectLater(api.get('/a'), throwsA(isA<NetworkFailure>()));
      expect(session.accessToken, 'old');
      requestTokens = (_) async => throw const SessionExpiredFailure();
      await expectLater(api.get('/a'), throwsA(isA<SessionExpiredFailure>()));
      expect(session.accessToken, isNull);
      expect(store.saved, isNull);
    },
  );

  test('a multipart body is not resent, but the next upload works', () async {
    await expectLater(
      api.post('/upload', body: FormData.fromMap({'a': 'b'})),
      throwsA(isA<ApiFailure>()),
    );
    expect(server.requests, hasLength(1));
    final again = await api.post('/upload', body: FormData.fromMap({'a': 'b'}));
    expect(again, {'ok': true});
  });

  test('a retry never runs under another account', () async {
    const other = (access: 'b', refresh: 'rb');
    // The account changes after the refresh succeeds and before the retry is sent.
    dio.interceptors.insert(
      0,
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (options.extra['auth_retried'] == true) await session.start(other);
          handler.next(options);
        },
      ),
    );
    await expectLater(
      api.post('/orders'),
      throwsA(isA<SessionExpiredFailure>()),
    );
    expect(server.requests, hasLength(1));
  });

  test('login does not use or refresh the current session', () async {
    await expectLater(
      api.post('/login', withSession: false),
      throwsA(isA<ApiFailure>()),
    );
    expect(
      server.requests.single.headers.containsKey('Authorization'),
      isFalse,
    );
    expect(refreshes, 0);
  });

  test(
    'a failed clear still ends the session and returns the tokens',
    () async {
      store.failClear = true;
      requestTokens = (_) async => throw const SessionExpiredFailure();
      await expectLater(
        session.refresh('old'),
        throwsA(isA<SessionExpiredFailure>()),
      );
      expect(session.accessToken, isNull);
      await session.start(old);
      expect(await session.end(), old);
    },
  );

  test('no request metadata contains the token', () async {
    await api.get('/a');
    for (final request in server.requests) {
      expect(
        '${request.extra}',
        isNot(anyOf(contains('old'), contains('new'))),
      );
    }
  });

  test('an empty 204 after a refresh is a success', () async {
    expect(await api.post('/empty'), isEmpty);
    expect(server.requests, hasLength(2));
    expect(await api.post('/empty'), isEmpty);
  });
}
