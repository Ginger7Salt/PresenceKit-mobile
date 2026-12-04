import 'package:flutter/foundation.dart';

import '../models/vault_models.dart';
import '../services/backend_client.dart';

/// Credential Vault state for the mobile client (PR-4).
///
/// Owns the masked credential list and the queue of pending fill-in
/// requests. Incoming `credential_request` events (poll queue or realtime
/// socket) enter through [handleCredentialRequest], which dedupes by
/// `credential_request_id` and drops expired requests. Plaintext secrets
/// are never stored here: a revealed secret is handed straight back to the
/// calling widget, and a secret being submitted exists only in the form
/// widget's transient state.
class VaultController extends ChangeNotifier {
  VaultController({
    required this.backend,
    required this.token,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final BackendClient Function() backend;
  final String? Function() token;
  final DateTime Function() _now;

  List<VaultCredential> credentials = const [];
  bool loading = false;
  String? error;

  final List<CredentialRequest> _pendingRequests = [];
  final Set<String> _seenRequestIds = {};
  CredentialRequest? _lastArrived;

  /// Pending fill-in requests, oldest first. Expired entries are pruned on
  /// every read so a stale card never lingers.
  List<CredentialRequest> get pendingRequests {
    _pruneExpired();
    return List.unmodifiable(_pendingRequests);
  }

  int get pendingCount => pendingRequests.length;

  /// The most recently arrived request, set exactly once per new request so
  /// the shell can pop the fill-in dialog. Consume with
  /// [takeLastArrived].
  CredentialRequest? get lastArrived => _lastArrived;

  CredentialRequest? takeLastArrived() {
    final arrived = _lastArrived;
    _lastArrived = null;
    return arrived;
  }

  String get _requireToken {
    final value = token()?.trim() ?? '';
    if (value.isEmpty) {
      throw const BackendException('Please enter an access credential first');
    }
    return value;
  }

  /// Entry point for a `credential_request` event (already parsed from
  /// the event's `credential_request` payload). Returns true when the
  /// request is new, pending and unexpired.
  bool handleCredentialRequest(CredentialRequest request) {
    final id = request.credentialRequestId;
    if (id.isEmpty || !request.isPending) return false;
    if (request.isExpiredAt(_now())) return false;
    if (!_seenRequestIds.add(id)) return false;
    _pendingRequests.add(request);
    _lastArrived = request;
    notifyListeners();
    return true;
  }

  void _pruneExpired() {
    final now = _now();
    _pendingRequests.removeWhere((request) => request.isExpiredAt(now));
  }

  void _dropRequest(String requestId) {
    _pendingRequests.removeWhere(
      (request) => request.credentialRequestId == requestId,
    );
    if (_lastArrived?.credentialRequestId == requestId) _lastArrived = null;
  }

  Future<void> loadCredentials() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      credentials = await backend().listVaultCredentials(
        token: _requireToken,
      );
    } on BackendException catch (e) {
      error = e.message;
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Refresh the pending list from the backend ledger (used when the vault
  /// page opens, to catch requests that arrived while the app was closed).
  Future<void> loadPendingRequests() async {
    try {
      final remote = await backend().listPendingVaultRequests(
        token: _requireToken,
      );
      var changed = false;
      for (final request in remote) {
        if (!request.isPending || request.isExpiredAt(_now())) continue;
        if (_seenRequestIds.add(request.credentialRequestId)) {
          _pendingRequests.add(request);
          changed = true;
        }
      }
      if (changed) notifyListeners();
    } on BackendException catch (e) {
      error = e.message;
      notifyListeners();
    } catch (e) {
      error = e.toString();
      notifyListeners();
    }
  }

  /// One-shot reveal; the plaintext is returned to the caller only.
  Future<String> reveal(String credentialId) {
    return backend().revealVaultCredential(
      credentialId,
      token: _requireToken,
    );
  }

  Future<VaultCredential> createCredential({
    required String label,
    required String secretValue,
    String kind = 'password',
    String siteName = '',
    String url = '',
    String username = '',
    String notes = '',
    bool enabled = true,
  }) async {
    final created = await backend().createVaultCredential(
      token: _requireToken,
      label: label,
      secretValue: secretValue,
      kind: kind,
      siteName: siteName,
      url: url,
      username: username,
      notes: notes,
      enabled: enabled,
    );
    credentials = [...credentials, created];
    notifyListeners();
    return created;
  }

  /// Submit the secret for a pending fill-in request. On success the
  /// request leaves the pending queue; on failure it stays so the owner
  /// can retry, and the error propagates to the dialog.
  Future<VaultCredential> submitForRequest(
    CredentialRequest request, {
    required String label,
    required String secretValue,
    required String kind,
    required String siteName,
    required String url,
    required String username,
    required String notes,
  }) async {
    final created = await backend().createVaultCredential(
      token: _requireToken,
      label: label,
      secretValue: secretValue,
      kind: kind,
      siteName: siteName,
      url: url,
      username: username,
      notes: notes,
      enabled: true,
      credentialRequestId: request.credentialRequestId,
    );
    credentials = [...credentials, created];
    _dropRequest(request.credentialRequestId);
    notifyListeners();
    return created;
  }

  Future<void> cancelRequest(CredentialRequest request) async {
    await backend().cancelVaultRequest(
      request.credentialRequestId,
      token: _requireToken,
    );
    _dropRequest(request.credentialRequestId);
    notifyListeners();
  }

  Future<VaultCredential> updateCredential(
    String credentialId, {
    String? label,
    String? secretValue,
    String? kind,
    String? siteName,
    String? url,
    String? username,
    String? notes,
    bool? enabled,
  }) async {
    final updated = await backend().patchVaultCredential(
      credentialId,
      token: _requireToken,
      label: label,
      secretValue: secretValue,
      kind: kind,
      siteName: siteName,
      url: url,
      username: username,
      notes: notes,
      enabled: enabled,
    );
    credentials = [
      for (final item in credentials)
        if (item.credentialId == credentialId) updated else item,
    ];
    notifyListeners();
    return updated;
  }

  Future<void> setEnabled(VaultCredential credential, bool enabled) async {
    // Optimistic toggle; roll back if the backend rejects it.
    credentials = [
      for (final item in credentials)
        if (item.credentialId == credential.credentialId)
          item.copyWith(enabled: enabled)
        else
          item,
    ];
    notifyListeners();
    try {
      await updateCredential(credential.credentialId, enabled: enabled);
    } catch (_) {
      credentials = [
        for (final item in credentials)
          if (item.credentialId == credential.credentialId)
            item.copyWith(enabled: !enabled)
          else
            item,
      ];
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteCredential(String credentialId) async {
    await backend().deleteVaultCredential(credentialId, token: _requireToken);
    credentials = [
      for (final item in credentials)
        if (item.credentialId != credentialId) item,
    ];
    notifyListeners();
  }
}
