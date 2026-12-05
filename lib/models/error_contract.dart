/// Three-repo error contract parser (EIR-1.0 / E0-01).
///
/// Canonical doc and fixtures live in the backend repo
/// (docs/contracts/three-repo/error-contract.md and
/// tests/fixtures/error_contract_v1.json); the mirrored fixture in
/// test/fixtures/error_contract_v1.json must stay byte-identical.
/// This mirrors the semantics of the backend reference parser
/// (core/errors/contract.py) and the desktop parser (errorContract.ts).
/// Wiring into BackendException / transport is E0-05.

class ParsedErrorContract {
  const ParsedErrorContract({
    required this.code,
    required this.category,
    required this.retryable,
    required this.executionState,
    this.retryAfterMs,
    this.message = '',
    this.traceId,
    this.errorId,
  });

  final String code;
  final String category;
  final bool retryable;
  final String executionState;
  final int? retryAfterMs;
  final String message;
  final String? traceId;
  final String? errorId;
}

const Map<String, String> _legacyCodeMap = {
  'invalid_token': 'auth.authentication_failed',
  'insufficient_scope': 'auth.insufficient_scope',
  'node_busy': 'resource.node_busy',
  'session_model_budget': 'resource.session_model_budget',
  'auth_rate_limited': 'auth.rate_limited',
  'dependency_unavailable': 'dependency.unavailable',
  'upstream_unavailable': 'dependency.unavailable',
  'request_conflict': 'request.conflict',
  'execution_outcome_unknown': 'execution.outcome_unknown',
  'too many failed auth attempts': 'auth.rate_limited',
};

const Map<String, ({String category, bool retryable})> _specDefaults = {
  'auth.authentication_failed': (category: 'authentication', retryable: false),
  'auth.insufficient_scope': (category: 'authorization', retryable: false),
  'auth.rate_limited': (category: 'rate_limit', retryable: true),
  'resource.node_busy': (category: 'resource_exhausted', retryable: true),
  'resource.session_model_budget':
      (category: 'resource_exhausted', retryable: false),
  'dependency.unavailable': (category: 'dependency', retryable: true),
  'request.conflict': (category: 'conflict', retryable: false),
  'protocol.invalid_response': (category: 'protocol', retryable: false),
  'execution.outcome_unknown': (category: 'execution', retryable: false),
  'network.timeout': (category: 'timeout', retryable: true),
  'network.connection_refused': (category: 'network', retryable: true),
  'network.connection_failed': (category: 'network', retryable: true),
  'network.dns_failed': (category: 'network', retryable: true),
  'network.tls_failed': (category: 'network', retryable: false),
  'sandbox.worker_unavailable': (category: 'dependency', retryable: true),
  'internal.unexpected': (category: 'internal', retryable: false),
};

const Map<String, ({String code, String state})> _transport = {
  'timeout': (code: 'network.timeout', state: 'not_started'),
  'connection_refused':
      (code: 'network.connection_refused', state: 'not_started'),
  'connection_failed': (code: 'network.connection_failed', state: 'not_started'),
  'dns_failed': (code: 'network.dns_failed', state: 'not_started'),
  'tls_failed': (code: 'network.tls_failed', state: 'not_started'),
  'malformed_response': (code: 'protocol.invalid_response', state: 'failed'),
};

String _codeFromStatus(int status) {
  if (status == 401) return 'auth.authentication_failed';
  if (status == 403) return 'auth.insufficient_scope';
  if (status == 404) return 'resource.not_found';
  if (status == 409) return 'request.conflict';
  if (status == 400 || status == 422) return 'validation.invalid_request';
  if (status == 429) return 'dependency.rate_limited';
  if (status >= 500) return 'dependency.unavailable';
  return 'internal.unexpected';
}

ParsedErrorContract _build(
  String code, {
  String? category,
  bool? retryable,
  int? retryAfterMs,
  String executionState = 'failed',
  String message = '',
  String? traceId,
  String? errorId,
}) {
  final canonical = _legacyCodeMap[code] ?? code;
  final spec = _specDefaults[canonical];
  var state = executionState;
  var canRetry = retryable ?? (spec?.retryable ?? false);
  if (canonical == 'execution.outcome_unknown' ||
      canonical.endsWith('outcome_unknown')) {
    state = 'outcome_unknown';
    canRetry = false;
  }
  return ParsedErrorContract(
    code: canonical,
    category: category ?? (spec?.category ?? 'internal'),
    retryable: canRetry,
    executionState: state,
    retryAfterMs: retryAfterMs,
    message: message,
    traceId: traceId,
    errorId: errorId,
  );
}

ParsedErrorContract parseErrorContract(
  Object? body, {
  int? httpStatus,
  Map<String, String> headers = const {},
  String? transportError,
}) {
  int? headerRetryMs;
  for (final entry in headers.entries) {
    if (entry.key.toLowerCase() == 'retry-after') {
      final seconds = double.tryParse(entry.value.trim());
      if (seconds != null) headerRetryMs = (seconds * 1000).round();
    }
  }
  ParsedErrorContract withHeader(ParsedErrorContract parsed) =>
      headerRetryMs == null
          ? parsed
          : ParsedErrorContract(
              code: parsed.code,
              category: parsed.category,
              retryable: parsed.retryable,
              executionState: parsed.executionState,
              retryAfterMs: headerRetryMs,
              message: parsed.message,
              traceId: parsed.traceId,
              errorId: parsed.errorId,
            );

  if (transportError != null) {
    final t = _transport[transportError] ?? _transport['connection_failed']!;
    return _build(t.code, executionState: t.state);
  }

  if (body is Map) {
    final envelope = body['error'];
    if (envelope is Map) {
      final code = envelope['code'];
      return withHeader(_build(
        code is String && code.isNotEmpty ? code : 'internal.unexpected',
        category: envelope['category'] is String
            ? envelope['category'] as String
            : null,
        retryable: envelope['retryable'] is bool
            ? envelope['retryable'] as bool
            : null,
        retryAfterMs:
            envelope['retry_after_ms'] is int ? envelope['retry_after_ms'] as int : null,
        executionState: envelope['execution_state'] is String
            ? envelope['execution_state'] as String
            : 'failed',
        message: envelope['message'] is String ? envelope['message'] as String : '',
        traceId: envelope['trace_id'] is String ? envelope['trace_id'] as String : null,
        errorId: envelope['error_id'] is String ? envelope['error_id'] as String : null,
      ));
    }
    final detail = body['detail'];
    if (detail is Map) {
      final code = detail['code'];
      if (code is String && code.isNotEmpty) {
        return withHeader(_build(
          code,
          retryable: detail['retryable'] is bool ? detail['retryable'] as bool : null,
          retryAfterMs:
              detail['retry_after_ms'] is int ? detail['retry_after_ms'] as int : null,
          message: detail['message'] is String ? detail['message'] as String : '',
        ));
      }
      final message = detail['message'] is String ? detail['message'] as String : '';
      if (httpStatus != null) {
        return withHeader(_build(_codeFromStatus(httpStatus), message: message));
      }
      return _build('internal.unexpected', message: message);
    }
    if (detail is String && detail.isNotEmpty) {
      if (_legacyCodeMap.containsKey(detail)) return withHeader(_build(detail));
      if (httpStatus != null) {
        return withHeader(_build(_codeFromStatus(httpStatus), message: detail));
      }
      return _build('internal.unexpected', message: detail);
    }
  }
  if (httpStatus != null) return withHeader(_build(_codeFromStatus(httpStatus)));
  return _build('internal.unexpected');
}
