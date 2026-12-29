import 'package:dio/dio.dart';

import '../error/failure.dart';
import 'auth_session.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._dio, this._session, {required String baseUrl})
    : _apiOrigin = Uri.parse(baseUrl).origin;

  /// Set in `extra` for requests unrelated to the session, such as sign-in.
  static const skipKey = 'auth_skip';
  static const _generationKey = 'auth_generation';
  static const _retriedKey = 'auth_retried';

  final Dio _dio;
  final AuthSession _session;
  final String _apiOrigin;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // A retry that started in an old session must not go out under another account.
    if (_isFromOldSession(options)) return handler.reject(_expired(options));

    final token = _session.accessToken;
    // Dio accepts absolute URLs and ignores baseUrl, so never send the token to another origin.
    if (token != null &&
        options.extra[skipKey] != true &&
        options.uri.origin == _apiOrigin) {
      options.headers['Authorization'] = 'Bearer $token';
      options.extra[_generationKey] = _session.generation.value;
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final header = options.headers['Authorization'];
    if (err.response?.statusCode != 401 ||
        options.extra[_generationKey] == null || // sent without a token
        options.extra[_retriedKey] == true ||
        header is! String) {
      return handler.next(err);
    }

    try {
      if (_isFromOldSession(options)) return handler.reject(_expired(options));
      await _session.refresh(header.substring('Bearer '.length));
      // This body was already consumed. The caller rebuilds it; the new token is ready.
      if (options.data is FormData || options.data is Stream) {
        return handler.next(err);
      }
      options.extra[_retriedKey] = true;
      final response = await _dio.fetch<dynamic>(options);
      // Empty response (204): with dynamic, Dio returns '' but the caller expects a Map or null.
      if (response.data == '' && options.responseType == ResponseType.json) {
        response.data = null;
      }
      handler.resolve(response);
    } on DioException catch (e) {
      handler.reject(e);
    } catch (e, stackTrace) {
      handler.reject(
        DioException(requestOptions: options, error: e, stackTrace: stackTrace),
      );
    }
  }

  bool _isFromOldSession(RequestOptions options) {
    final generation = options.extra[_generationKey];
    return generation != null && generation != _session.generation.value;
  }

  DioException _expired(RequestOptions options) => DioException(
    requestOptions: options,
    error: const SessionExpiredFailure(),
  );
}
