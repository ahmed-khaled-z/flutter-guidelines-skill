import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../error/failure.dart';

class FailureView extends StatelessWidget {
  const FailureView({required this.failure, required this.onRetry, super.key});
  final Failure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.all(16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            context.tr(_messageKey(context)),
            textAlign: TextAlign.center,
          ),
        ),
        TextButton(onPressed: onRetry, child: Text(context.tr('common.retry'))),
      ],
    ),
  );

  String _messageKey(BuildContext context) => switch (failure) {
    NetworkFailure() => 'errors.network',
    SessionExpiredFailure() => 'errors.session_expired',
    ApiFailure(:final code) when context.trExists('errors.$code') =>
      'errors.$code',
    ApiFailure() || UnexpectedFailure() => 'errors.unknown',
  };
}
