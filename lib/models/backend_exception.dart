import 'error_contract.dart';

/// Backend failure with optional structured contract fields (E0-05).
///
/// The legacy shape (message + statusCode) is unchanged for existing
/// callers; when the transport parsed a structured error body, the
/// contract fields ride along so Outbox / presenters can decide from
/// code + execution_state instead of guessing from the status alone.
class BackendException implements Exception {
  const BackendException(
    this.message, {
    this.statusCode,
    this.code,
    this.category,
    this.retryable,
    this.executionState,
    this.traceId,
    this.retryAfterMs,
  });

  final String message;
  final int? statusCode;

  /// Canonical contract code (e.g. `auth.rate_limited`), when known.
  final String? code;
  final String? category;

  /// Whether this specific failure may be safely retried, when known.
  final bool? retryable;

  /// not_started / failed / outcome_unknown / …, when known.
  final String? executionState;
  final String? traceId;
  final int? retryAfterMs;

  factory BackendException.fromParsed(
    ParsedErrorContract parsed, {
    required String message,
    int? statusCode,
  }) {
    return BackendException(
      message,
      statusCode: statusCode,
      code: parsed.code,
      category: parsed.category,
      retryable: parsed.retryable,
      executionState: parsed.executionState,
      traceId: parsed.traceId,
      retryAfterMs: parsed.retryAfterMs,
    );
  }

  bool get isSessionNotFound =>
      statusCode == 404 && message == 'session_not_found';

  bool get isInFlight => statusCode == 202 && message == 'in_flight';

  bool get isOutcomeUnknown =>
      executionState == 'outcome_unknown' ||
      (statusCode == 503 && message == 'execution_outcome_unknown');

  @override
  String toString() => message;
}

class SessionScopeUnsupportedException extends BackendException {
  const SessionScopeUnsupportedException() : super('session_scope_unsupported');
}

class BackendRequestCancelled extends BackendException {
  const BackendRequestCancelled() : super('request_cancelled');
}
