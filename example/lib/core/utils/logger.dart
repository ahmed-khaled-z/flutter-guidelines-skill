import 'package:flutter/foundation.dart';

/// Type and stack only. The exception text may contain response data.
void reportError(Object error, StackTrace stackTrace) {
  if (kDebugMode) debugPrint('${error.runtimeType}\n$stackTrace');
  // Send the same two values to the project's error tracker here.
}
