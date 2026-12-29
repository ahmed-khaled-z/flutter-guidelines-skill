/// The UI translates the type or code and never shows the exception text.
sealed class Failure implements Exception {
  const Failure();

  /// The server refused access, so the visible data must be removed.
  bool get revokesAccess => switch (this) {
    SessionExpiredFailure() || ApiFailure(status: 401 || 403) => true,
    _ => false,
  };
}

final class NetworkFailure extends Failure {
  const NetworkFailure();
}

final class SessionExpiredFailure extends Failure {
  const SessionExpiredFailure();
}

final class ApiFailure extends Failure {
  const ApiFailure({required this.status, required this.code, this.requestId});
  final int status;
  final String code;
  final String? requestId;
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure();
}
