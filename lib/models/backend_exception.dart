class BackendException implements Exception {
  const BackendException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  bool get isSessionNotFound =>
      statusCode == 404 && message == 'session_not_found';

  bool get isInFlight => statusCode == 202 && message == 'in_flight';

  bool get isOutcomeUnknown =>
      statusCode == 503 && message == 'execution_outcome_unknown';

  @override
  String toString() => message;
}

class SessionScopeUnsupportedException extends BackendException {
  const SessionScopeUnsupportedException() : super('session_scope_unsupported');
}

class BackendRequestCancelled extends BackendException {
  const BackendRequestCancelled() : super('request_cancelled');
}
