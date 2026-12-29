import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:example_app/core/error/failure.dart';
import 'package:example_app/features/products/domain/entities/product.dart';
import 'package:example_app/features/products/domain/repositories/products_repository.dart';
import 'package:example_app/features/products/domain/use_cases/get_products_use_case.dart';
import 'package:example_app/features/products/presentation/cubit/products_cubit.dart';
import 'package:example_app/features/products/presentation/screens/products_screen.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockRepository extends Mock implements ProductsRepository {}

class _Loader extends AssetLoader {
  const _Loader();
  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async {
    final l = locale.languageCode;
    return {
      'products': {'title': 'title-$l', 'empty': 'empty-$l'},
      'common': {
        'search': 'search-$l',
        'retry': 'retry-$l',
        'refresh': 'refresh-$l',
        'load_more': 'more-$l',
      },
      'errors': {'network': 'network-$l', 'unknown': 'unknown-$l'},
    };
  }
}

Product _product(String id) =>
    Product(id: id, name: 'Product $id', priceMinor: 123456789);

void main() {
  late _MockRepository repository;
  setUp(() => repository = _MockRepository());
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      EasyLocalization(
        path: 'unused',
        assetLoader: const _Loader(),
        supportedLocales: const [Locale('ar'), Locale('en')],
        startLocale: const Locale('ar'),
        saveLocale: false,
        child: Builder(
          builder: (context) => MaterialApp(
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            home: BlocProvider(
              create: (_) =>
                  ProductsCubit(GetProductsUseCase(repository))..load(),
              child: const ProductsView(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('failure, retry, empty state and debounced search', (
    tester,
  ) async {
    when(() => repository.fetchPage()).thenThrow(const NetworkFailure());
    await pump(tester);
    expect(find.text('network-ar'), findsOneWidget);

    when(() => repository.fetchPage())
        .thenAnswer((_) async => const ProductPage(items: []));
    await tester.tap(find.text('retry-ar'));
    await tester.pumpAndSettle();
    expect(find.text('empty-ar'), findsOneWidget);

    when(() => repository.fetchPage(search: 'milk'))
        .thenAnswer((_) async => const ProductPage(items: []));
    await tester.enterText(find.byType(TextField), 'mi');
    await tester.enterText(find.byType(TextField), 'milk');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    verify(() => repository.fetchPage(search: 'milk')).called(1);
    verifyNever(() => repository.fetchPage(search: 'mi'));
  });

  testWidgets('text follows a language change on the open screen', (
    tester,
  ) async {
    when(() => repository.fetchPage())
        .thenAnswer((_) async => const ProductPage(items: []));
    await pump(tester);
    expect(find.text('title-ar'), findsOneWidget);
    await tester
        .element(find.byType(ProductsView))
        .setLocale(const Locale('en'));
    await tester.pumpAndSettle();
    expect(find.text('title-en'), findsOneWidget);
    expect(find.text('empty-en'), findsOneWidget);
    expect(find.text('search-en'), findsOneWidget);
  });

  testWidgets('a short page still reaches the next one', (tester) async {
    when(
      () => repository.fetchPage(),
    ).thenAnswer((_) async => const ProductPage(items: [], nextCursor: 'c1'));
    when(() => repository.fetchPage(cursor: 'c1'))
        .thenAnswer((_) async => ProductPage(items: [_product('2')]));
    await pump(tester);
    await tester.tap(find.text('more-ar'));
    await tester.pumpAndSettle();
    expect(find.text('Product 2'), findsOneWidget);
  });

  testWidgets('a failed refresh shows above the kept items', (tester) async {
    when(() => repository.fetchPage())
        .thenAnswer((_) async => ProductPage(items: [_product('1')]));
    await pump(tester);
    when(() => repository.fetchPage()).thenThrow(const NetworkFailure());
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();
    expect(find.text('Product 1'), findsOneWidget);
    expect(find.text('network-ar'), findsOneWidget);
  });

  testWidgets('no overflow at 360 width with 2x text', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    when(() => repository.fetchPage())
        .thenAnswer((_) async => ProductPage(items: [_product('1')]));
    await pump(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Product 1'), findsOneWidget);
  });
}
