# Navigation

Code: `example/lib/app.dart`. Tests: `example/test/app_test.dart`, `navigator_key_test.dart`. The example has no router, sign-in screen, deep links or notifications; the rules below say how to add them.

- Routes live in `AppRouter`, each screen has a `routeName`, and an unknown route has its own screen.
- `App` gives `MaterialApp` a `key` that changes with the session, so every sign-in or sign-out closes all screens and Cubits.

## Rules tied to the session

1. **Session expiry:** `home` in `App` shows the sign-in screen when there is no session. Do not `push` it.
2. **Deep links:** use `onGenerateInitialRoutes` instead of `home`; Flutter forbids both together. The launch link is opened again by every new `MaterialApp` and can cover the sign-in screen. With no session, return the sign-in screen only. After the first session change (`generation != 0`), ignore the link.
3. **Notifications without a context:** use `App.navigatorKey.currentState`.
   - `null` means the app is still starting or the session just changed. Save the destination and open it from the first screen once it is showing. Waiting one frame is not enough.
   - If the session changed, drop the old account's destination.
   - With no session, do not open a destination that needs one. Leave the sign-in screen visible.
4. **Never use a fixed `navigatorKey`.** It moves the old Navigator, with the previous account's screens and data, into the new app. With a router package, create a new router for each session.
