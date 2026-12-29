import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Screen extends StatefulWidget {
  const _Screen(this.account);
  final String account;
  @override
  State<_Screen> createState() => _ScreenState();
}

class _ScreenState extends State<_Screen> {
  late final loadedFor = widget.account; // like data loaded once
  @override
  Widget build(BuildContext context) => Text('data of $loadedFor');
}

void main() {
  Future<void> switchAccount(
    WidgetTester tester,
    GlobalKey<NavigatorState> Function(int) key,
  ) async {
    Widget app(int session, String account) => MaterialApp(
      key: ValueKey(session),
      navigatorKey: key(session),
      home: _Screen(account),
    );
    await tester.pumpWidget(app(1, 'A'));
    expect(find.text('data of A'), findsOneWidget);
    await tester.pumpWidget(app(2, 'B'));
    await tester.pumpAndSettle();
  }

  testWidgets('a fixed navigator key carries the old account screens over', (
    tester,
  ) async {
    final fixed = GlobalKey<NavigatorState>();
    await switchAccount(tester, (_) => fixed);
    expect(find.text('data of A'), findsOneWidget);
  });

  testWidgets('a key per session drops them', (tester) async {
    await switchAccount(tester, GlobalObjectKey<NavigatorState>.new);
    expect(find.text('data of A'), findsNothing);
    expect(find.text('data of B'), findsOneWidget);
  });

  group('cold start from a deep link, then logout', () {
    Route<void> page(String text) =>
        MaterialPageRoute(builder: (_) => Text(text));

    Future<void> logout(
      WidgetTester tester,
      String link,
      Widget Function(int session) app,
    ) async {
      tester.platformDispatcher.defaultRouteNameTestValue = link;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(app(0));
      await tester.pumpAndSettle();
      expect(find.text('link'), findsOneWidget);
      await tester.pumpWidget(app(1));
      await tester.pumpAndSettle();
    }

    for (final link in ['https://example.com/orders/42', '/orders/42']) {
      testWidgets('home alone reopens $link', (tester) async {
        await logout(
          tester,
          link,
          (session) => MaterialApp(
            key: ValueKey(session),
            home: Text(session == 0 ? 'home' : 'login'),
            onGenerateRoute: (_) => page('link'),
          ),
        );
        expect(find.text('link'), findsOneWidget);
        expect(find.text('login'), findsNothing);
      });

      testWidgets('onGenerateInitialRoutes shows login for $link', (
        tester,
      ) async {
        await logout(
          tester,
          link,
          (session) => MaterialApp(
            key: ValueKey(session),
            onGenerateRoute: (_) => page('link'),
            onGenerateInitialRoutes: (_) => [
              if (session == 0) ...[
                page('home'),
                page('link'),
              ] else
                page('login'),
            ],
          ),
        );
        expect(find.text('login'), findsOneWidget);
        expect(find.text('link'), findsNothing);
      });
    }

    testWidgets('home cannot be combined with onGenerateInitialRoutes', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: const Text(''),
          onGenerateInitialRoutes: (_) => [page('x')],
        ),
      );
      expect(tester.takeException(), isAssertionError);
    });
  });
}
