import '../../domain/entities/product.dart';

class ProductModel {
  const ProductModel({
    required this.id,
    required this.name,
    required this.priceMinor,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) => ProductModel(
    id: json['id'] as String,
    name: json['name'] as String,
    priceMinor: json['price_minor'] as int,
  );

  final String id;
  final String name;
  final int priceMinor;

  Product toEntity() => Product(id: id, name: name, priceMinor: priceMinor);
}
