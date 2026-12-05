import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:presencekit_mobile/models/error_contract.dart';

/// E0-01: shared three-repo error contract fixtures. The fixture file is a
/// byte-identical mirror of the backend canonical file
/// (tests/fixtures/error_contract_v1.json in PresenceKit); all three repos
/// must derive identical code/category/retryable/execution_state.
void main() {
  final raw = File('test/fixtures/error_contract_v1.json').readAsStringSync();
  final data = jsonDecode(raw) as Map<String, dynamic>;
  final cases = (data['cases'] as List).cast<Map<String, dynamic>>();

  test('fixture declares contract version 1.0', () {
    expect(data['contract_version'], '1.0');
    expect(cases.length, greaterThanOrEqualTo(16));
  });

  for (final c in cases) {
    test('fixture: ${c['name']}', () {
      final headers = <String, String>{};
      (c['headers'] as Map).forEach((k, v) => headers['$k'] = '$v');
      final parsed = parseErrorContract(
        c['body'],
        httpStatus: c['http_status'] as int?,
        headers: headers,
        transportError: c['transport_error'] as String?,
      );
      final expected = c['expected'] as Map<String, dynamic>;
      expect(parsed.code, expected['code']);
      expect(parsed.category, expected['category']);
      expect(parsed.retryable, expected['retryable']);
      expect(parsed.executionState, expected['execution_state']);
      expect(parsed.retryAfterMs, expected['retry_after_ms']);
    });
  }

  test('partial object detail without code falls back to status semantics', () {
    final parsed = parseErrorContract(
      {
        'detail': {'message': 'only a message'}
      },
      httpStatus: 500,
    );
    expect(parsed.code, 'dependency.unavailable');
    expect(parsed.message, 'only a message');
  });
}
