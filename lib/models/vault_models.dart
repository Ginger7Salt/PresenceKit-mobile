// Credential Vault models (PR-4). Contract: backend
// docs/contracts/three-repo/credential-vault.md §10.
//
// Plaintext secrets never live in these models: list views carry only the
// backend mask (`secret_value` is the fixed mask, `secret_preview` a masked
// tail). A revealed secret is returned to the caller as a bare string and
// kept only in page-local widget state.

/// The credential kinds the backend accepts (`core/credential_vault.KINDS`).
const List<String> vaultCredentialKinds = [
  'password',
  'api_key',
  'token',
  'cookie',
  'ssh_key',
  'other',
];

class VaultCredential {
  const VaultCredential({
    required this.credentialId,
    required this.label,
    required this.kind,
    required this.siteName,
    required this.url,
    required this.username,
    required this.notes,
    required this.enabled,
    required this.secretPreview,
  });

  factory VaultCredential.fromJson(Map<String, dynamic> json) {
    return VaultCredential(
      credentialId: (json['credential_id'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      kind: (json['kind'] ?? 'password').toString(),
      siteName: (json['site_name'] ?? '').toString(),
      url: (json['url'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
      enabled: json['enabled'] == true,
      secretPreview: (json['secret_preview'] ?? '••••••••').toString(),
    );
  }

  final String credentialId;
  final String label;
  final String kind;
  final String siteName;
  final String url;
  final String username;
  final String notes;
  final bool enabled;

  /// Masked preview from the backend (`••••` + last two chars, or full mask).
  final String secretPreview;

  VaultCredential copyWith({bool? enabled}) {
    return VaultCredential(
      credentialId: credentialId,
      label: label,
      kind: kind,
      siteName: siteName,
      url: url,
      username: username,
      notes: notes,
      enabled: enabled ?? this.enabled,
      secretPreview: secretPreview,
    );
  }
}

/// A fill-in request created by the main agent (`request_credential_input`).
/// Carries prefill metadata only — never a secret.
class CredentialRequest {
  const CredentialRequest({
    required this.credentialRequestId,
    required this.label,
    required this.kind,
    required this.siteName,
    required this.url,
    required this.username,
    required this.notes,
    required this.sandboxTaskId,
    required this.status,
    this.expiresAt,
  });

  factory CredentialRequest.fromJson(Map<String, dynamic> json) {
    final rawExpiry = json['expires_at'];
    return CredentialRequest(
      credentialRequestId: (json['credential_request_id'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      kind: (json['kind'] ?? 'password').toString(),
      siteName: (json['site_name'] ?? '').toString(),
      url: (json['url'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
      sandboxTaskId: (json['sandbox_task_id'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      expiresAt: rawExpiry is num
          ? DateTime.fromMillisecondsSinceEpoch((rawExpiry * 1000).round())
          : null,
    );
  }

  final String credentialRequestId;
  final String label;
  final String kind;
  final String siteName;
  final String url;
  final String username;
  final String notes;
  final String sandboxTaskId;
  final String status;
  final DateTime? expiresAt;

  bool get isPending => status == 'pending';

  bool isExpiredAt(DateTime now) =>
      expiresAt != null && !expiresAt!.isAfter(now);
}
