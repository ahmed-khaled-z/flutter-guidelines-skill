import 'package:flutter/foundation.dart';

import '../error/failure.dart';
import '../utils/logger.dart';

typedef Tokens = ({String access, String refresh});

abstract interface class TokenStore {
  Future<Tokens?> read();
  Future<void> write(Tokens tokens);
  Future<void> clear();
}

/// The only owner of the tokens. Every sign-in or sign-out changes [generation],
/// so the result of a refresh started in an older session is dropped.
class AuthSession {
  AuthSession({required this._store, required this._requestTokens});

  final TokenStore _store;

  /// Throws [SessionExpiredFailure] only when the server confirms the refresh token is rejected.
  final Future<Tokens> Function(String refreshToken) _requestTokens;

  Tokens? _tokens;
  final _generation = ValueNotifier(0);
  Future<String>? _refreshing;
  Future<void> _storage = Future.value();

  /// The app listens to this and rebuilds its screens, so the old account data disappears.
  ValueListenable<int> get generation => _generation;
  String? get accessToken => _tokens?.access;

  Future<void> restore() async => _tokens = await _store.read();

  Future<void> start(Tokens tokens) {
    _reset(tokens);
    return _enqueue(() => _store.write(tokens));
  }

  /// Closes the session locally at once and returns the old tokens so the server can revoke them.
  Future<Tokens?> end() async {
    final old = _tokens;
    _reset(null);
    try {
      await _enqueue(_store.clear);
    } catch (error, stackTrace) {
      // Still return the tokens: revoking them on the server is what really ends the session.
      reportError(error, stackTrace);
    }
    return old;
  }

  /// [usedToken] is the token the request was sent with when it got a 401.
  Future<String> refresh(String usedToken) async {
    final current = _tokens;
    if (current == null) throw const SessionExpiredFailure();
    if (current.access != usedToken) return current.access; // already refreshed
    return _refreshing ??= _refresh(current.refresh);
  }

  Future<String> _refresh(String refreshToken) async {
    final generation = _generation.value;
    try {
      final tokens = await _requestTokens(refreshToken);
      if (generation != _generation.value) throw const SessionExpiredFailure();
      _tokens = tokens;
      await _enqueue(() => _store.write(tokens));
      if (generation != _generation.value) throw const SessionExpiredFailure();
      return tokens.access;
    } on SessionExpiredFailure {
      if (generation == _generation.value) await end();
      rethrow;
    } finally {
      if (generation == _generation.value) _refreshing = null;
    }
  }

  void _reset(Tokens? tokens) {
    _refreshing = null;
    _tokens = tokens;
    _generation.value++;
  }

  /// Writes and clears run in order, so an old write cannot land after sign-out.
  Future<void> _enqueue(Future<void> Function() action) {
    final result = _storage.then((_) => action());
    _storage = result.catchError((_) {});
    return result;
  }
}
