import 'package:equatable/equatable.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/product.dart';

enum ProductsStatus { loading, loaded, failure }

class ProductsState extends Equatable {
  const ProductsState({
    this.status = ProductsStatus.loading,
    this.items = const [],
    this.nextCursor,
    this.search = '',
    this.isLoadingMore = false,
    this.failure,
    this.loadMoreFailure,
  });

  final ProductsStatus status;
  final List<Product> items;
  final String? nextCursor;
  final String search;
  final bool isLoadingMore;

  /// First load or refresh failed.
  final Failure? failure;

  /// Only the next page failed. Items loaded before it stay.
  final Failure? loadMoreFailure;

  bool get hasMore => nextCursor != null;

  /// Nullable fields are passed as functions: `failure: () => null`.
  /// Otherwise "clear the value" and "leave it as is" look the same.
  ProductsState copyWith({
    ProductsStatus? status,
    List<Product>? items,
    String? Function()? nextCursor,
    String? search,
    bool? isLoadingMore,
    Failure? Function()? failure,
    Failure? Function()? loadMoreFailure,
  }) => ProductsState(
    status: status ?? this.status,
    items: items ?? this.items,
    nextCursor: nextCursor != null ? nextCursor() : this.nextCursor,
    search: search ?? this.search,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    failure: failure != null ? failure() : this.failure,
    loadMoreFailure: loadMoreFailure != null
        ? loadMoreFailure()
        : this.loadMoreFailure,
  );

  @override
  List<Object?> get props => [
    status,
    items,
    nextCursor,
    search,
    isLoadingMore,
    failure,
    loadMoreFailure,
  ];
}
