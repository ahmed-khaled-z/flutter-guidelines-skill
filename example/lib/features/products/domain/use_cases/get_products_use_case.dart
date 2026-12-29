import '../entities/product.dart';
import '../repositories/products_repository.dart';

class GetProductsUseCase {
  const GetProductsUseCase(this._repository);
  final ProductsRepository _repository;

  Future<ProductPage> call({String? cursor, String search = ''}) {
    final query = search.trim();
    return _repository.fetchPage(
      cursor: cursor,
      search: query.length < 2 ? null : query,
    );
  }
}
