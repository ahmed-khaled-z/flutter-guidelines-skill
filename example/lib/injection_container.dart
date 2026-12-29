import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import 'core/auth/auth_interceptor.dart';
import 'core/auth/inject_auth.dart';
import 'core/network/api_provider.dart';
import 'features/products/inject_products.dart';

final getIt = GetIt.instance;

void setupServiceLocator({required String baseUrl}) {
  injectAuth(getIt, baseUrl: baseUrl);
  getIt
    ..registerLazySingleton<Dio>(() {
      final dio = ApiProvider.createDio(baseUrl);
      dio.interceptors.add(AuthInterceptor(dio, getIt(), baseUrl: baseUrl));
      return dio;
    })
    ..registerLazySingleton(() => ApiProvider(getIt()));
  injectProducts(getIt);
}
