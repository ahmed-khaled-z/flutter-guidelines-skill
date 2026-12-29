# Performance

**Measure first.** Use profile mode on the weakest real device you support, with realistic data ([Flutter](https://docs.flutter.dev/perf/ui-performance)). Debug numbers do not count. Set a target for each heavy screen and put the result in the PR.

## Building

- `ListView.builder` or `SliverList`, with `ValueKey(id)` on items that change.
- Rebuild less: `BlocSelector` or `buildWhen` around heavy parts, `setState` in the smallest widget. Prefer separate widgets to many `_buildX` methods, so `const` works.
- No sorting, parsing or filtering of large lists in `build`.
- Avoid `Opacity` in animations, and needless clipping or `saveLayer` ([Flutter](https://docs.flutter.dev/perf/best-practices)).

## Data

- Page large lists by cursor. `offset` repeats or skips items when data changes between pages. Provide a load-more button, because a short page does not scroll.
- On mobile, Dio already decodes large JSON (50 KB and up) in an isolate. Move later heavy work to `compute` only if measurement shows the need.
- The web [has no isolates](https://docs.flutter.dev/perf/isolates): `Isolate.run` does not work and `compute` stays on the same thread. Ask the server for smaller responses.
- Stop polling and timers when the app goes to the background.

## Images

- Request a suitable size from the server.
- On mobile, set `cacheWidth` in physical pixels: `(width * MediaQuery.devicePixelRatioOf(context)).ceil()`. On the web, `Image.network` [ignores it](https://api.flutter.dev/flutter/widgets/Image/Image.network.html).
