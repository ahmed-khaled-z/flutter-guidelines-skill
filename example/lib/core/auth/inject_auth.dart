import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

import '../error/failure.dart';
import '../network/api_provider.dart';
import 'auth_session.dart';
import 'secure_token_store.dart';

void injectAuth(GetIt getIt, {required String baseUrl}) {
  // No AuthInterceptor here, so the refresh request cannot refresh itself.
  final refreshApi = ApiProvider(ApiProvider.createDio(baseUrl));

  getIt
    ..registerLazySingleton<TokenStore>(
      () => const SecureTokenStore(
        FlutterSecureStorage(
          // Readable even when iOS starts the app in the background on a locked device.
          iOptions: IOSOptions(
            accessibility: KeychainAccessibility.first_unlock_this_device,
          ),
        ),
      ),
    )
    ..registerLazySingleton(
      () => AuthSession(
        store: getIt(),
        requestTokens: (refreshToken) =>
            _requestTokens(refreshApi, refreshToken),
      ),
    );
}

Future<Tokens> _requestTokens(ApiProvider api, String refreshToken) async {
  try {
    final json = await api.post(
      '/auth/refresh',
      body: {'refresh_token': refreshToken},
    );
    return (
      access: json['access_token'] as String,
      // A server that does not rotate the refresh token may omit it.
      refresh: json['refresh_token'] as String? ?? refreshToken,
    );
  } on ApiFailure catch (failure) {
    // The code this API uses for a rejected refresh token. A timeout is not a rejection.
    if (failure.code == 'invalid_grant') throw const SessionExpiredFailure();
    rethrow;
  }
}
