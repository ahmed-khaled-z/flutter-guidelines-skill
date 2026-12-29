import '../../../../../core/network/api_provider.dart';
import '../../models/product_model.dart';

class ProductsRemoteDataSource {
  const ProductsRemoteDataSource(this._api);
  final ApiProvider _api;

  Future<({List<ProductModel> items, String? nextCursor})> fetchPage({
    String? cursor,
    String? search,
  }) async {
    final json = await _api.get(
      '/products',
      query: {'limit': 20, 'cursor': ?cursor, 'search': ?search},
    );
    return (
      items: [
        for (final item in json['data'] as List)
          ProductModel.fromJson(item as Map<String, dynamic>),
      ],
      nextCursor: json['next_cursor'] as String?,
    );
  }
}
