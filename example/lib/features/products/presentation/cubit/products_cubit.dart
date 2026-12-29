import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../domain/use_cases/get_products_use_case.dart';
import 'products_state.dart';

class ProductsCubit extends Cubit<ProductsState> {
  ProductsCubit(this._getProducts) : super(const ProductsState());

  final GetProductsUseCase _getProducts;
  Timer? _debounce;
  int _request = 0; // responses with an older number are ignored

  Future<void> load() async {
    final request = ++_request;
    // loading even when items are visible, so loadMore cannot run during a refresh
    emit(
      state.copyWith(
        status: ProductsStatus.loading,
        isLoadingMore: false,
        failure: () => null,
        loadMoreFailure: () => null,
      ),
    );
    try {
      final page = await _getProducts(search: state.search);
      if (isClosed || request != _request) return;
      emit(
        state.copyWith(
          status: ProductsStatus.loaded,
          items: page.items,
          nextCursor: () => page.nextCursor,
        ),
      );
    } on Failure catch (failure) {
      if (isClosed || request != _request) return;
      _emitFailure(failure);
    }
  }

  /// [retry] is for the retry button only, so scrolling does not resend after a failure.
  Future<void> loadMore({bool retry = false}) async {
    if (state.status == ProductsStatus.loading ||
        state.isLoadingMore ||
        !state.hasMore) {
      return;
    }
    if (state.loadMoreFailure != null && !retry) return;
    final request = _request;
    emit(state.copyWith(isLoadingMore: true, loadMoreFailure: () => null));
    try {
      final page = await _getProducts(
        cursor: state.nextCursor,
        search: state.search,
      );
      if (isClosed || request != _request) return;
      emit(
        state.copyWith(
          items: [...state.items, ...page.items],
          nextCursor: () => page.nextCursor,
          isLoadingMore: false,
        ),
      );
    } on Failure catch (failure) {
      if (isClosed || request != _request) return;
      if (failure.revokesAccess) return _emitFailure(failure);
      emit(
        state.copyWith(isLoadingMore: false, loadMoreFailure: () => failure),
      );
    }
  }

  void search(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      emit(
        state.copyWith(search: query, items: const [], nextCursor: () => null),
      );
      unawaited(load());
    });
  }

  /// A temporary failure keeps the items; refused access removes them.
  void _emitFailure(Failure failure) => emit(
    state.copyWith(
      status: ProductsStatus.failure,
      failure: () => failure,
      isLoadingMore: false,
      items: failure.revokesAccess ? const [] : null,
      nextCursor: failure.revokesAccess ? () => null : null,
    ),
  );

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
