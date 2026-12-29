import 'package:equatable/equatable.dart';

class Product extends Equatable {
  const Product({
    required this.id,
    required this.name,
    required this.priceMinor,
  });
  final String id;
  final String name;

  /// Price in the smallest currency unit, never a double.
  final int priceMinor;

  @override
  List<Object?> get props => [id, name, priceMinor];
}

class ProductPage extends Equatable {
  const ProductPage({required this.items, this.nextCursor});
  final List<Product> items;
  final String? nextCursor;

  @override
  List<Object?> get props => [items, nextCursor];
}
