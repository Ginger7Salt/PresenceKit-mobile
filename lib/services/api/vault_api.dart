import '../../models/vault_models.dart';
import 'backend_transport.dart';

/// Credential Vault endpoint group (`/vault/*`, PR-4).
///
/// The backend requires the `admin` scope for every vault endpoint
/// (contract §10.5); the token is whatever credential the owner configured
/// in this app, passed through the same transport as every other call.
/// Responses never contain plaintext except the explicit one-shot reveal.
mixin BackendVaultApi on BackendTransportCore {
  Future<List<VaultCredential>> listVaultCredentials({
    required String token,
  }) async {
    final result = await requestInternal('/vault/credentials', token: token);
    final raw = result['credentials'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((item) => VaultCredential.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  /// One-shot decrypt for the owner's explicit "view" tap. The returned
  /// plaintext must stay in transient UI state only.
  Future<String> revealVaultCredential(
    String credentialId, {
    required String token,
  }) async {
    final result = await requestInternal(
      '/vault/credentials/${Uri.encodeComponent(credentialId)}/reveal',
      token: token,
      method: 'POST',
      body: const {},
    );
    return (result['secret_value'] ?? '').toString();
  }

  Future<VaultCredential> createVaultCredential({
    required String token,
    required String label,
    required String secretValue,
    String kind = 'password',
    String siteName = '',
    String url = '',
    String username = '',
    String notes = '',
    bool enabled = true,
    String credentialRequestId = '',
  }) async {
    final result = await requestInternal(
      '/vault/credentials',
      token: token,
      method: 'POST',
      body: {
        'label': label,
        'secret_value': secretValue,
        'kind': kind,
        'site_name': siteName,
        'url': url,
        'username': username,
        'notes': notes,
        'enabled': enabled,
        if (credentialRequestId.isNotEmpty)
          'credential_request_id': credentialRequestId,
      },
    );
    final raw = result['credential'];
    if (raw is! Map) {
      throw const BackendException('保险箱返回格式不正确');
    }
    return VaultCredential.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<VaultCredential> patchVaultCredential(
    String credentialId, {
    required String token,
    String? label,
    String? secretValue,
    String? kind,
    String? siteName,
    String? url,
    String? username,
    String? notes,
    bool? enabled,
  }) async {
    final result = await requestInternal(
      '/vault/credentials/${Uri.encodeComponent(credentialId)}',
      token: token,
      method: 'PATCH',
      body: {
        if (label != null) 'label': label,
        if (secretValue != null && secretValue.isNotEmpty)
          'secret_value': secretValue,
        if (kind != null) 'kind': kind,
        if (siteName != null) 'site_name': siteName,
        if (url != null) 'url': url,
        if (username != null) 'username': username,
        if (notes != null) 'notes': notes,
        if (enabled != null) 'enabled': enabled,
      },
    );
    final raw = result['credential'];
    if (raw is! Map) {
      throw const BackendException('保险箱返回格式不正确');
    }
    return VaultCredential.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<void> deleteVaultCredential(
    String credentialId, {
    required String token,
  }) async {
    await requestInternal(
      '/vault/credentials/${Uri.encodeComponent(credentialId)}',
      token: token,
      method: 'DELETE',
    );
  }

  Future<List<CredentialRequest>> listPendingVaultRequests({
    required String token,
  }) async {
    final result = await requestInternal(
      '/vault/requests/pending',
      token: token,
    );
    final raw = result['requests'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((item) => CredentialRequest.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  Future<void> cancelVaultRequest(
    String requestId, {
    required String token,
  }) async {
    await requestInternal(
      '/vault/requests/${Uri.encodeComponent(requestId)}/cancel',
      token: token,
      method: 'POST',
      body: const {},
    );
  }
}
