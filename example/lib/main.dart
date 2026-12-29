import 'dart:ui';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/auth/auth_session.dart';
import 'core/utils/logger.dart';
import 'injection_container.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    reportError(details.exception, details.stack ?? StackTrace.current);
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    reportError(error, stackTrace);
    return true;
  };

  await EasyLocalization.ensureInitialized();
  setupServiceLocator(
    baseUrl: checkBaseUrl(const String.fromEnvironment('API_BASE_URL')),
  );
  try {
    await getIt<AuthSession>().restore();
  } catch (error, stackTrace) {
    // Open the app signed out instead of showing a blank screen.
    reportError(error, stackTrace);
  }

  runApp(
    EasyLocalization(
      path: 'assets/lang',
      supportedLocales: const [Locale('ar'), Locale('en')],
      fallbackLocale: const Locale('ar'),
      child: const App(),
    ),
  );
}

/// HTTPS is required. HTTP is only for local development in debug builds.
String checkBaseUrl(String value, {bool allowHttp = kDebugMode}) {
  final uri = Uri.tryParse(value);
  final secure =
      uri != null &&
      (uri.isScheme('https') || (allowHttp && uri.isScheme('http')));
  if (!secure || uri.host.isEmpty) {
    throw StateError('API_BASE_URL must be a valid https URL');
  }
  return value;
}
