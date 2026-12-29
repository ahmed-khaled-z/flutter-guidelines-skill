# Auth and security

Code: `example/lib/core/auth/` (`auth_session`, `auth_interceptor`, `secure_token_store`, `inject_auth`). Tests: `example/test/auth_test.dart`. Copy the four files together; the checks depend on each other.

## Tokens

- Mobile: [`flutter_secure_storage`](https://pub.dev/packages/flutter_secure_storage), both tokens as one value so a crash cannot mix two accounts.
- The token goes only to the API's origin. Dio accepts an absolute URL and [ignores `baseUrl`](https://pub.dev/documentation/dio/latest/dio/RequestOptions/path.html), so the interceptor compares origins.

## Web

- Anything JavaScript can read is exposed to XSS, and [OWASP](https://cheatsheetseries.owasp.org/cheatsheets/HTML5_Security_Cheat_Sheet.html) advises against keeping sessions in local storage. Prefer a server-set cookie with `HttpOnly`, `Secure` and `SameSite`, plus CSRF protection.
- API on another origin: set `extra: {'withCredentials': true}` on the API `Dio` only. The server returns the exact origin and `Access-Control-Allow-Credentials: true` ([CORS](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CORS)).
- The example is for token sessions. With a cookie, remove `injectAuth`, `AuthInterceptor` and `restore()`, and supply your own value for the `key` and `navigatorKey` in `App` that changes on every sign-in and sign-out.
- If a rotating refresh token must live in the browser, tabs need a shared lock (Web Locks).

## Refresh

- One refresh at a time, however many requests got `401`. With rotation, two parallel refreshes can revoke the session ([RFC 9700](https://www.rfc-editor.org/rfc/rfc9700.html#section-4.14.2)).
- End the session only when the server confirms the refresh token is rejected, such as `invalid_grant`. A lost connection or `5xx` does not sign the user out.
- Drop a refresh or retry that started before a sign-out or account change. It never continues under the new account.
- Send sign-in with `withSession: false`. If the API returns `401` for reasons other than the token, exclude those requests too, because a request is resent after a refresh.
- `FormData` and `Stream` bodies cannot be resent. The session refreshes, the request fails, and the caller builds a new body.

## Sign-out

1. If there is unsent work, warn the user first.
2. Call `session.end()`, then revoke on the server with the tokens it returns.
3. Clear all stored user data and cache ([ASVS 14.3](https://raw.githubusercontent.com/OWASP/ASVS/master/5.0/en/0x23-V14-Data-Protection.md)). A response that started before sign-out must not be written to the cache.
4. Screens and Cubits are rebuilt by the `key` in `App`; see [navigation.md](navigation.md).

If "sign out of all devices" fails, tell the user it failed.

## Everything else

- **Permissions** are enforced by the server.
- **Secrets:** anything in the build can be read, `--dart-define` included. [Obfuscation](https://docs.flutter.dev/deployment/obfuscate) is not protection.
- **Logs and error trackers:** error type, code, `request_id` and stack only ([OWASP](https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html)). `LogInterceptor` in debug only, without headers or bodies. It still prints the full URL and `extra`, so keep sensitive data out of both.
- **Input:** validate deep links, notification payloads and local storage. They never grant access.
- **Connection:** HTTPS only (`checkBaseUrl` in `example/lib/main.dart`). Never bypass certificate checks.
- **Dependencies:** commit `pubspec.lock` and use `--enforce-lockfile` in CI. Check a package's latest release and maintenance before adding it.
- **Android release:** add `android.permission.INTERNET` to `android/app/src/main/AndroidManifest.xml`; the template [allows network in development only](https://docs.flutter.dev/deployment/android). Send a real request from a release build. Use a real [signing key](https://developer.android.com/studio/publish/app-signing) and keep sensitive data out of [backup](https://developer.android.com/identity/data/autobackup).

## Session tests

- Two `401`s together cause one refresh.
- Sign-out during a refresh does not bring the session back.
- A lost connection does not sign the user out.
- The token never goes to another origin.
- A request from one account is never resent under another.
- A retried request with an empty `204` succeeds.
