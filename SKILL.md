---
name: flutter-guidelines
description: House rules for writing Flutter apps with clean architecture, Cubit, get_it, Dio and easy_localization, with a tested example app. Use when creating, changing or reviewing Flutter or Dart app code - a new project, feature, screen, Cubit, repository, API call, sign-in or session, navigation, translation, or tests - and when fixing security or performance problems in a Flutter app.
license: MIT
---

# Flutter guidelines

## Before writing

- **The project wins.** Its written decisions, structure and packages override this skill. Apply these rules to the code you are asked to write; do not restructure an existing project or swap its libraries unless asked.
- Create a file when something uses it. No empty files or speculative methods.
- `example/` is a small app whose tests pass. Copy the pattern, not the domain: endpoints, field names, `invalid_grant` and the error shape are samples to match to the real API.

Read the reference when the task touches it:

| Task | Read |
|---|---|
| Sign-in, tokens, sign-out, account switch, personal data, logs, Android release | [auth-and-security.md](references/auth-and-security.md) |
| Routes, deep links, opening notifications, session expiry | [navigation.md](references/navigation.md) |
| Slow or heavy screens, long lists, images, measuring | [performance.md](references/performance.md) |
| Cache, offline, web, splitting into packages | [optional.md](references/optional.md) |

## Structure

```
lib/
├── config/{app_helper,router,theme}/
├── core/{auth,error,network,utils,widgets}/
├── features/[feature]/
│   ├── data/{data_sources/{remote,local},models,repositories}/
│   ├── domain/{entities,repositories,use_cases}/
│   ├── presentation/{cubit,screens,widgets}/
│   └── inject_[feature].dart
├── app.dart
├── injection_container.dart
└── main.dart
```

Dependencies point one way: `presentation → domain ← data`.

- `domain` has no Flutter, Dio or JSON. Repository interfaces return entities, not models.
- `presentation` never imports from `data`.
- A feature never imports another feature's files. Shared code goes in `core`.
- The Cubit calls a use case. A small project may call the repository directly, as one decision for the whole project.

Full feature to follow: `example/lib/features/products/`.

## Code

- `const` where possible, `super.key` on widgets, `required` for what is required.
- Text comes from translations, colors from `Theme.of(context).colorScheme`. No repeated literal sizes.
- Close controllers, timers and subscriptions in `dispose` or `close`.
- After an `await` in a widget: `if (!context.mounted) return;` before using `context`.
- Delete unused code.

## Startup and DI

Example: `example/lib/main.dart`, `app.dart`, `injection_container.dart`.

- `main` does only what the first screen needs. Other services start after the first frame, and their failure does not stop the app.
- Unexpected errors reach `reportError` from `main`. Check reporting on every supported platform, web included.
- Ask for permissions when the user reaches the feature, not in `main`.
- The API address comes from `--dart-define` at build time, never Remote Config, and must be HTTPS.
- `registerLazySingleton` for `Dio`, `ApiProvider`, data sources, repositories and use cases; `registerFactory` for Cubits. One `Dio` for the API, and a separate one without session data for token refresh and for any other server.
- Call `getIt` only in composition code (`main`, `app.dart`, `inject_*.dart`) and `BlocProvider.create`. Other classes take dependencies in the constructor.

## Network and errors

Example: `example/lib/core/network/api_provider.dart`, `core/error/failure.dart`.

- Every request goes through `ApiProvider`, has a timeout, and fails with a sealed `Failure`. Repositories throw it and Cubits catch it. No `dartz` or `Either`.
- `_toFailure` is the only place that knows the API's error shape.
- Send queries with `queryParameters`, never by joining strings into the URL.
- Do not check connectivity first. Send the request and handle `NetworkFailure`.
- `408`, `429`, `502`, `503`, `504` and lost connections are temporary. A GET may retry a limited number of times with growing, randomized delays, respecting `Retry-After`, inside an interceptor.
- Never retry a write automatically without an idempotency key the server supports.
- `401` refreshes once, only for requests sent with a token. `403` is shown to the user. Neither falls back to cached data.
- If there is an OpenAPI spec, generate the client from it.

## Cubit and state

Example: `example/lib/features/products/presentation/cubit/`.

- One immutable state per screen: loading, data, empty, failure. Make a new list; never `add` to or `sort` the one in state.
- `copyWith` takes nullable fields as `T? Function()?`, so "clear" and "leave as is" differ.
- Load once, in `BlocProvider.create`. The widget that calls `context.read` sits below the provider.
- A temporary failure keeps visible data. Session expiry or `403` removes it.
- Initial-load failure and next-page failure are separate. Retry the next page with the same cursor.
- Refresh and load-more never run together. Ignore responses older than the latest request, and responses after close (`isClosed`).
- Catch `Failure` only. No blanket `catch (e)` and never show `e.toString()`. Where an unexpected error becomes `UnexpectedFailure`, report it there.
- No translated text, `BuildContext` or router in a Cubit. Dialogs, snackbars and navigation go in `BlocListener`, not `build`.
- Create, edit, delete: disable the button while saving and use the server's response. After an optimistic update, roll back by `id`, not index.
- Search: debounce, and search on the server when the list is paged.

## Screens and translation

- Every data screen has loading, empty, failure with retry, and data.
- `easy_localization`: `context.tr('key')` in widgets, not `'key'.tr()`, so open screens follow a language change. The package saves the language; do not save it again. Use `Locale('ar')` unless a country matters. Same keys in every file, `assets/lang/` in `pubspec.yaml`, and the languages in `CFBundleLocalizations` in the iOS `Info.plist`.
- RTL: `EdgeInsetsDirectional`, `AlignmentDirectional`, `start`/`end`. Links and Latin codes stay `TextDirection.ltr`.
- Numbers, money and dates are formatted only in `AppFormats`. Money is an `int` in the smallest unit, with its number of decimals from the API. Dates travel in UTC and display in local time.
- Choose layouts by available width, not device type. Two layouts share one Cubit and the same features.
- Accessibility: a button for everything done by gesture, 48×48 touch targets, 4.5:1 contrast, translated labels on icons, and a working screen at large text sizes.
- Forms: error beside the field, and keep the input when saving fails. Confirm permanent deletion.

## Always, even without opening a reference

- Tokens live in secure storage, never `SharedPreferences`, and go only to the API's origin. On the web, prefer an `HttpOnly` cookie.
- No secrets in the app or `--dart-define`. The server enforces permissions; hiding a button does not.
- No tokens, passwords, request bodies or personal data in logs or error trackers.
- Sign-out clears stored user data, cache, screens and Cubits.
- Deep links, notification payloads and local storage are untrusted input.
- Long lists use a builder and cursor paging, with a load-more button. No heavy work in `build`.

## Tests

Example: `example/test/`. Use `mocktail`; `bloc_test` is optional.

- **Cubit and use case:** success, failure, stale response, close during a request.
- **Repository and data source:** JSON mapping, each error type, malformed response.
- **Lists:** refresh during load-more, retry of a failed page, a page shorter than the screen.
- **Widgets:** the four states, RTL, 360 wide with large text, language change while open. Wrap in `EasyLocalization`.
- **Session:** cases listed in [auth-and-security.md](references/auth-and-security.md).

```bash
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```

## Before finishing

Check each item that applies, and say which ones you could not check.

- [ ] Four states present, failure can be retried
- [ ] No hard-coded text; correct in every supported language and direction
- [ ] No overflow at 360 wide or with large text
- [ ] Controllers, timers and subscriptions closed
- [ ] No token or personal data in logs, no `e.toString()` shown
- [ ] Long lists built lazily and paged
- [ ] Success and failure tested, `flutter analyze` clean
- [ ] Android release build made a real request
- [ ] Heavy screen measured in profile mode on a real device
