import 'package:flutter_test/flutter_test.dart';
import 'package:presencekit_mobile/controllers/chat/chat_dispatch.dart';
import 'package:presencekit_mobile/models/backend_exception.dart';
import 'package:presencekit_mobile/models/error_presenter.dart';
import 'package:presencekit_mobile/models/error_contract.dart';
import 'package:presencekit_mobile/services/api/backend_transport.dart';
import 'package:presencekit_mobile/services/mobile_outbox_store.dart';

void main() {
  group('parseBackendExceptionInternal (E0-05)', () {
    test('structured envelope keeps code/state and safe message', () {
      final error = BackendTransportCore.parseBackendExceptionInternal(
        '{"error":{"code":"execution.outcome_unknown","category":"execution",'
        '"severity":"error","message":"result unknown","retryable":false,'
        '"execution_state":"outcome_unknown","trace_id":"t1"}}',
        503,
      );
      expect(error.code, 'execution.outcome_unknown');
      expect(error.executionState, 'outcome_unknown');
      expect(error.isOutcomeUnknown, isTrue);
      expect(error.message, 'result unknown');
      expect(error.traceId, 't1');
    });

    test('map detail message is used, never the Map toString', () {
      final error = BackendTransportCore.parseBackendExceptionInternal(
        '{"detail":{"code":"llm.provider_unavailable","message":"模型服务暂时不可用","retryable":true}}',
        502,
      );
      expect(error.message, '模型服务暂时不可用');
      expect(error.message, isNot(contains('{code:')));
      expect(error.code, 'llm.provider_unavailable');
      expect(error.retryable, isTrue);
    });

    test('string detail and session scope codes keep legacy behaviour', () {
      final error = BackendTransportCore.parseBackendExceptionInternal(
        '{"detail":"session_not_found"}',
        404,
      );
      expect(error.message, 'session_not_found');
      expect(error.isSessionNotFound, isTrue);
    });

    test('429 distinguishes auth rate limit from node busy by code', () {
      final authLimited = BackendTransportCore.parseBackendExceptionInternal(
        '{"detail":{"code":"auth_rate_limited","message":"too many attempts","retryable":true}}',
        429,
        retryAfter: '30',
      );
      expect(authLimited.code, 'auth.rate_limited');
      expect(authLimited.retryAfterMs, 30000);
      final busy = BackendTransportCore.parseBackendExceptionInternal(
        '{"detail":{"code":"node_busy","message":"node busy","retryable":true}}',
        429,
      );
      expect(busy.code, 'resource.node_busy');
    });
  });

  group('outboxStateForDispatchError (E0-05)', () {
    test('structured outcome_unknown stays outcomeUnknown even undispatched',
        () {
      const error = BackendException(
        'x',
        statusCode: 503,
        executionState: 'outcome_unknown',
      );
      expect(
        outboxStateForDispatchError(error, dispatched: false),
        OutboxState.outcomeUnknown,
      );
    });

    test('structured not_started is retryable even after dispatch', () {
      const error = BackendException(
        'x',
        statusCode: 503,
        executionState: 'not_started',
        retryable: true,
      );
      expect(
        outboxStateForDispatchError(error, dispatched: true),
        OutboxState.retryableFailed,
      );
    });

    test('confirmed non-retryable failure is blocked', () {
      const error = BackendException(
        'x',
        statusCode: 500,
        executionState: 'failed',
        retryable: false,
      );
      expect(
        outboxStateForDispatchError(error, dispatched: true),
        OutboxState.blocked,
      );
    });

    test('legacy heuristic preserved without structured fields', () {
      expect(
        outboxStateForDispatchError(
          const BackendException('x', statusCode: 403),
          dispatched: true,
        ),
        OutboxState.blocked,
      );
      expect(
        outboxStateForDispatchError(
          const BackendException('x', statusCode: 500),
          dispatched: false,
        ),
        OutboxState.retryableFailed,
      );
      expect(
        outboxStateForDispatchError(
          const BackendException('x', statusCode: 500),
          dispatched: true,
        ),
        OutboxState.outcomeUnknown,
      );
    });
  });

  group('presentError (E0-05)', () {
    test('outcome_unknown never offers retry', () {
      final parsed = parseErrorContract(
        {'detail': 'execution_outcome_unknown'},
        httpStatus: 503,
      );
      final presented = presentError(parsed);
      expect(presented.canRetry, isFalse);
      expect(presented.messageKey, 'errors.execution.outcome_unknown');
    });

    test('dedupes by error id', () {
      final parsed = parseErrorContract({
        'error': {
          'code': 'network.timeout',
          'category': 'network',
          'severity': 'error',
          'message': 't',
          'retryable': true,
          'execution_state': 'not_started',
          'error_id': 'err_9',
        },
      }, httpStatus: 0);
      final deduper = ErrorDeduper();
      expect(deduper.shouldShow(presentError(parsed)), isTrue);
      expect(deduper.shouldShow(presentError(parsed)), isFalse);
    });
  });
}
