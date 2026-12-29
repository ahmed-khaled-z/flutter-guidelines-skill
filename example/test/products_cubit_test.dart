import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:example_app/core/error/failure.dart';
import 'package:example_app/features/products/domain/entities/product.dart';
import 'package:example_app/features/products/domain/repositories/products_repository.dart';
import 'package:example_app/features/products/domain/use_cases/get_products_use_case.dart';
import 'package:example_app/features/products/presentation/cubit/products_cubit.dart';
import 'package:example_app/features/products/presentation/cubit/products_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements ProductsRepository {}

Product _product(String id) => Product(id: id, name: id, priceMinor: 1050);

void main() {
  late _MockRepository repository;
  late ProductsCubit cubit;

  setUp(() {
    repository = _MockRepository();
    cubit = ProductsCubit(GetProductsUseCase(repository));
  });
  tearDown(() => cubit.close());

  test('loadMore appends using the cursor', () async {
    when(() => repository.fetchPage()).thenAnswer(
      (_) async => ProductPage(items: [_product('1')], nextCursor: 'c1'),
    );
    when(() => repository.fetchPage(cursor: 'c1'))
        .thenAnswer((_) async => ProductPage(items: [_product('2')]));
    await cubit.load();
    await cubit.loadMore();
    expect(cubit.state.items.map((p) => p.id), ['1', '2']);
    expect(cubit.state.hasMore, isFalse);
  });

  test('failed refresh keeps items and exposes the failure', () async {
    when(() => repository.fetchPage())
        .thenAnswer((_) async => ProductPage(items: [_product('1')]));
    await cubit.load();
    when(() => repository.fetchPage()).thenThrow(const NetworkFailure());
    await cubit.load();
    expect(cubit.state.items, hasLength(1));
    expect(cubit.state.status, ProductsStatus.failure);
    expect(cubit.state.failure, isA<NetworkFailure>());
  });

  test('an older response never overwrites a newer one', () async {
    final slow = Completer<ProductPage>();
    when(() => repository.fetchPage()).thenAnswer((_) => slow.future);
    final first = cubit.load();
    when(() => repository.fetchPage())
        .thenAnswer((_) async => ProductPage(items: [_product('new')]));
    await cubit.load();
    slow.complete(ProductPage(items: [_product('old')]));
    await first;
    expect(cubit.state.items.single.id, 'new');
  });

  test('a response after close does not throw', () async {
    final slow = Completer<ProductPage>();
    when(() => repository.fetchPage()).thenAnswer((_) => slow.future);
    final pending = cubit.load();
    await cubit.close();
    slow.complete(const ProductPage(items: []));
    await expectLater(pending, completes);
  });

  Future<void> loadFirstPage() async {
    when(() => repository.fetchPage()).thenAnswer(
      (_) async => ProductPage(items: [_product('1')], nextCursor: 'c1'),
    );
    await cubit.load();
  }

  test('loadMore during a refresh sends no request', () async {
    await loadFirstPage();
    final slow = Completer<ProductPage>();
    when(() => repository.fetchPage()).thenAnswer((_) => slow.future);
    when(() => repository.fetchPage(cursor: 'c1'))
        .thenAnswer((_) async => ProductPage(items: [_product('stale')]));
    final refresh = cubit.load();
    final more = cubit.loadMore();
    slow.complete(ProductPage(items: [_product('new')], nextCursor: 'c2'));
    await Future.wait([refresh, more]);
    expect(cubit.state.items.map((p) => p.id), ['new']);
    verifyNever(() => repository.fetchPage(cursor: 'c1'));
  });

  test('losing access clears the items', () async {
    await loadFirstPage();
    when(() => repository.fetchPage())
        .thenThrow(const ApiFailure(status: 403, code: 'forbidden'));
    await cubit.load();
    expect(cubit.state.items, isEmpty);
    expect(cubit.state.hasMore, isFalse);
  });

  test('a failed page keeps items and retries the same cursor', () async {
    await loadFirstPage();
    when(() => repository.fetchPage(cursor: 'c1'))
        .thenThrow(const NetworkFailure());
    await cubit.loadMore();
    await cubit.loadMore(); // scroll: no automatic retry
    verify(() => repository.fetchPage(cursor: 'c1')).called(1);
    expect(cubit.state.items.single.id, '1');

    when(() => repository.fetchPage(cursor: 'c1'))
        .thenAnswer((_) async => ProductPage(items: [_product('2')]));
    await cubit.loadMore(retry: true);
    expect(cubit.state.items.map((p) => p.id), ['1', '2']);
    expect(cubit.state.loadMoreFailure, isNull);
  });

  test('paging still works after a failed refresh', () async {
    await loadFirstPage();
    when(() => repository.fetchPage()).thenThrow(const NetworkFailure());
    await cubit.load();
    when(() => repository.fetchPage(cursor: 'c1'))
        .thenAnswer((_) async => ProductPage(items: [_product('2')]));
    await cubit.loadMore();
    expect(cubit.state.items.map((p) => p.id), ['1', '2']);
  });
}
