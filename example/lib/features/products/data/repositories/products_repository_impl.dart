import '../../../../core/error/failure.dart';
import '../../../../core/utils/logger.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/products_repository.dart';
import '../data_sources/remote/products_remote_data_source.dart';

class ProductsRepositoryImpl implements ProductsRepository {
  const ProductsRepositoryImpl(this._remote);
  final ProductsRemoteDataSource _remote;

  @override
  Future<ProductPage> fetchPage({String? cursor, String? search}) async {
    try {
      final page = await _remote.fetchPage(cursor: cursor, search: search);
      return ProductPage(
        items: [for (final model in page.items) model.toEntity()],
        nextCursor: page.nextCursor,
      );
    } on Failure {
      rethrow;
    } catch (error, stackTrace) {
      // Malformed response. Report it here: the Cubit only sees UnexpectedFailure.
      reportError(error, stackTrace);
      Error.throwWithStackTrace(const UnexpectedFailure(), stackTrace);
    }
  }
}
