import 'package:flutter_test/flutter_test.dart';
import 'package:presencekit_mobile/controllers/vault_controller.dart';
import 'package:presencekit_mobile/models/app_models.dart';
import 'package:presencekit_mobile/models/vault_models.dart';

Map<String, dynamic> _requestPayload({
  String id = 'creq_0123456789abcdef',
  String status = 'pending',
  double? expiresAt,
}) {
  return {
    'credential_request_id': id,
    'label': 'GitHub 主账号',
    'kind': 'password',
    'site_name': 'GitHub',
    'url': 'https://github.com/login',
    'username': 'owner',
    'notes': '需要 2FA',
    'sandbox_task_id': 'task-1',
    'status': status,
    'expires_at': expiresAt ?? (DateTime.now().millisecondsSinceEpoch / 1000 + 600),
  };
}

void main() {
  group('CredentialRequest.fromJson', () {
    test('parses the contract payload shape', () {
      final request = CredentialRequest.fromJson(_requestPayload());
      expect(request.credentialRequestId, 'creq_0123456789abcdef');
      expect(request.label, 'GitHub 主账号');
      expect(request.kind, 'password');
      expect(request.url, 'https://github.com/login');
      expect(request.username, 'owner');
      expect(request.sandboxTaskId, 'task-1');
      expect(request.isPending, isTrue);
      expect(request.expiresAt, isNotNull);
    });
  });

  group('MobilePollResult credential_request events', () {
    test('keeps event items despite empty content and parses the payload', () {
      final result = MobilePollResult.fromJson({
        'ok': true,
        'active': true,
        'messages': [
          {
            'id': 'evt-1',
            'seq': 7,
            'type': 'credential_request',
            'content': '',
            'user_id': '',
            'char_id': '',
            'timestamp': 1770000000.0,
            'credential_request': _requestPayload(),
          },
          {'id': 'noise', 'seq': 8, 'content': '', 'user_id': ''},
        ],
      });
      expect(result.messages, hasLength(1));
      final message = result.messages.single;
      expect(message.isCredentialRequestEvent, isTrue);
      expect(message.credentialRequest!.label, 'GitHub 主账号');
      expect(message.seq, 7);
      // The queue stash shape round-trips the event payload.
      final stashed = message.toQueueItemJson();
      expect(stashed['type'], 'credential_request');
      expect(
        (stashed['credential_request'] as Map)['credential_request_id'],
        'creq_0123456789abcdef',
      );
    });
  });

  group('VaultController.handleCredentialRequest', () {
    VaultController controller() => VaultController(
      backend: () => throw StateError('backend must not be called'),
      token: () => 'fixture-token',
    );

    test('accepts a fresh pending request once and dedupes by id', () {
      final vault = controller();
      final request = CredentialRequest.fromJson(_requestPayload());
      expect(vault.handleCredentialRequest(request), isTrue);
      expect(vault.handleCredentialRequest(request), isFalse);
      expect(vault.pendingCount, 1);
      expect(vault.takeLastArrived()?.credentialRequestId, request.credentialRequestId);
      expect(vault.takeLastArrived(), isNull);
    });

    test('drops expired and non-pending requests', () {
      final vault = controller();
      final expired = CredentialRequest.fromJson(
        _requestPayload(
          id: 'creq_expired',
          expiresAt: DateTime.now().millisecondsSinceEpoch / 1000 - 5,
        ),
      );
      expect(vault.handleCredentialRequest(expired), isFalse);
      final cancelled = CredentialRequest.fromJson(
        _requestPayload(id: 'creq_cancelled', status: 'cancelled'),
      );
      expect(vault.handleCredentialRequest(cancelled), isFalse);
      expect(vault.pendingCount, 0);
    });
  });

  group('VaultCredential.fromJson', () {
    test('keeps only metadata and the masked preview', () {
      final credential = VaultCredential.fromJson({
        'credential_id': 'cred_abc',
        'label': 'GitHub 主账号',
        'kind': 'password',
        'site_name': 'GitHub',
        'url': 'https://github.com',
        'username': 'owner',
        'notes': '',
        'enabled': true,
        'secret_value': '••••••••',
        'secret_preview': '••••yz',
      });
      expect(credential.credentialId, 'cred_abc');
      expect(credential.enabled, isTrue);
      expect(credential.secretPreview, '••••yz');
    });
  });
}
