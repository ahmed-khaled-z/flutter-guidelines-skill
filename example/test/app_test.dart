import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:example_app/app.dart';
import 'package:example_app/core/auth/auth_session.dart';
import 'package:example_app/features/products/domain/entities/product.dart';
import 'package:example_app/features/products/domain/repositories/products_repository.dart';
import 'package:example_app/injection_container.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockRepository extends Mock implements ProductsRepository {}

Set<String> _keys(Map<String, dynamic> json, [String prefix = '']) => {
  for (final MapEntry(:key, :value) in json.entries)
    if (value is Map<String, dynamic>)
      ..._keys(value, '$prefix$key.')
    else
      '$prefix$key',
};

void main() {
  test('every language has the same keys', () {
    Set<String> keys(String l) => _keys(
      jsonDecode(File('assets/lang/$l.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    expect(keys('ar'), keys('en'));
  });

  testWidgets('real translations load, and logout drops the old account data', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final repository = _MockRepository();
    when(() => repository.fetchPage()).thenAnswer(
      (_) async => const ProductPage(
        items: [Product(id: '1', name: 'Account A item', priceMinor: 100)],
      ),
    );
    setupServiceLocator(baseUrl: 'https://api.example.com');
    addTearDown(getIt.reset);
    getIt
      ..unregister<ProductsRepository>()
      ..registerSingleton<ProductsRepository>(repository);

    await tester.runAsync(() async {
      await EasyLocalization.ensureInitialized();
      await tester.pumpWidget(
        EasyLocalization(
          path: 'assets/lang',
          supportedLocales: const [Locale('ar'), Locale('en')],
          startLocale: const Locale('en'),
          saveLocale: false,
          child: const App(),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(find.text('Products'), findsOneWidget);
    expect(find.text('Account A item'), findsOneWidget);

    when(() => repository.fetchPage())
        .thenAnswer((_) async => const ProductPage(items: []));
    expect(App.navigatorKey.currentState, isNotNull);
    await tester.runAsync(getIt<AuthSession>().end);
    expect(App.navigatorKey.currentState, isNull);
    await tester.pump(); // one frame is not enough
    expect(App.navigatorKey.currentState, isNull);
    await tester.pumpAndSettle();
    expect(App.navigatorKey.currentState, isNotNull);
    expect(find.text('Account A item'), findsNothing);
    expect(find.text('No products'), findsOneWidget);
  });
}
