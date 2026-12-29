import '../../../../core/error/failure.dart';
import '../entities/product.dart';

abstract interface class ProductsRepository {
  /// Throws a [Failure] when the request fails.
  Future<ProductPage> fetchPage({String? cursor, String? search});
}
