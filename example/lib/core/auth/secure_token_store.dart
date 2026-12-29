import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'auth_session.dart';

/// For mobile and desktop. On the web, use an HttpOnly cookie instead.
class SecureTokenStore implements TokenStore {
  const SecureTokenStore(this._storage);
  final FlutterSecureStorage _storage;

  static const _key = 'session';

  @override
  Future<Tokens?> read() async {
    final value = await _storage.read(key: _key);
    if (value == null) return null;
    final json = jsonDecode(value) as Map<String, dynamic>;
    return (
      access: json['access'] as String,
      refresh: json['refresh'] as String,
    );
  }

  /// One value, so a crash midway cannot mix tokens from two accounts.
  @override
  Future<void> write(Tokens tokens) => _storage.write(
    key: _key,
    value: jsonEncode({'access': tokens.access, 'refresh': tokens.refresh}),
  );

  @override
  Future<void> clear() => _storage.delete(key: _key);
}
