import 'package:get_it/get_it.dart';

import 'data/data_sources/remote/products_remote_data_source.dart';
import 'data/repositories/products_repository_impl.dart';
import 'domain/repositories/products_repository.dart';
import 'domain/use_cases/get_products_use_case.dart';
import 'presentation/cubit/products_cubit.dart';

void injectProducts(GetIt getIt) {
  getIt
    ..registerLazySingleton(() => ProductsRemoteDataSource(getIt()))
    ..registerLazySingleton<ProductsRepository>(
      () => ProductsRepositoryImpl(getIt()),
    )
    ..registerLazySingleton(() => GetProductsUseCase(getIt()))
    ..registerFactory(
      () => ProductsCubit(getIt()),
    ); // a new instance per screen
}
