# Only when the project needs it

The example does not include these.

## Simple cache

- [`shared_preferences`](https://pub.dev/packages/shared_preferences) for small preferences only, through `SharedPreferencesAsync` or `SharedPreferencesWithCache`; plain `SharedPreferences` is legacy. Large or important server data goes in a database such as Drift.
- Show old data marked as old, and give it an expiry.
- Tie the cache to the user and clear it on sign-out. Never answer a `401` or `403` from it.

## Full offline

- Screens read the local database; sync updates it.
- Save a write together with its queue entry in one transaction, with one idempotency key for all attempts.
- Decide first, with the user: what is allowed offline, who wins a conflict, and what the user sees when the server rejects a write.
- Filter and `LIMIT` in SQL, not after reading the whole table.
- On the web, storage depends on the browser and response headers. Do not rely on OPFS without checking ([Drift](https://raw.githubusercontent.com/simolus3/drift/develop/docs/content/platforms/web.md)).

## Web

- The service worker does not store API responses, and the server sends sensitive ones with `Cache-Control: no-store`.
- Keep no sensitive data offline in the browser.
- `--wasm` and deferred loading: check [current support](https://docs.flutter.dev/platform-integration/web/wasm) and measure both builds before choosing.

## Large app

- Split into packages when build time or teams need it, not on day one.
