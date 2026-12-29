import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'core/auth/auth_session.dart';
import 'features/products/presentation/screens/products_screen.dart';
import 'injection_container.dart';

class App extends StatelessWidget {
  const App({super.key});

  /// Navigation without a context. Changes with the session: a fixed key would carry the old
  /// Navigator, with its screens and data, to the new account. Read it when needed, never store it.
  /// `currentState` is null at startup and right after the session changes.
  static GlobalKey<NavigatorState> get navigatorKey =>
      GlobalObjectKey<NavigatorState>(getIt<AuthSession>().generation.value);

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: getIt<AuthSession>().generation,
    builder: (context, generation, _) => MaterialApp(
      // A new key on every sign-in or sign-out closes all screens and Cubits.
      key: ValueKey(generation),
      navigatorKey: navigatorKey,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      home: const ProductsScreen(), // or the sign-in screen when there is no session
    ),
  );
}
