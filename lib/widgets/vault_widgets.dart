import 'dart:async';

import 'package:flutter/material.dart';

import '../controllers/vault_controller.dart';
import '../l10n/l10n.dart';
import '../models/app_models.dart' show YxPalette;
import '../models/backend_exception.dart';
import '../models/vault_models.dart';
import 'common_widgets.dart';
import 'vault_form_widgets.dart';

void _showVaultError(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

/// Settings-page target: the owner's password vault (PR-4).
///
/// Lists credentials masked, reveals a secret only on an explicit tap
/// (one-shot backend reveal, shown in a dialog and dropped when it
/// closes), and surfaces pending fill-in requests at the top. Plaintext
/// exists only in transient widget state of this page's dialogs — never
/// in the controller, local storage or logs.
class VaultPage extends StatefulWidget {
  const VaultPage({super.key, required this.c, required this.controller});

  final YxPalette c;
  final VaultController controller;

  @override
  State<VaultPage> createState() => _VaultPageState();
}

class _VaultPageState extends State<VaultPage> {
  VaultController get _controller => widget.controller;
  YxPalette get c => widget.c;

  @override
  void initState() {
    super.initState();
    unawaited(_controller.loadCredentials());
    unawaited(_controller.loadPendingRequests());
  }

  Future<void> _reveal(VaultCredential credential) async {
    final l10n = context.l10n;
    try {
      final secret = await _controller.reveal(credential.credentialId);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(credential.label, style: serif(c, 18)),
          content: SelectableText(secret, style: mono(c, 15, color: c.ink1)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.vaultClose),
            ),
          ],
        ),
      );
    } on BackendException catch (e) {
      if (mounted) _showVaultError(context, e.message);
    } catch (e) {
      if (mounted) _showVaultError(context, e.toString());
    }
  }

  Future<void> _delete(VaultCredential credential) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.vaultDeleteConfirmTitle),
        content: Text(l10n.vaultDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.vaultCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              l10n.vaultDelete,
              style: TextStyle(color: c.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _controller.deleteCredential(credential.credentialId);
    } on BackendException catch (e) {
      if (mounted) _showVaultError(context, e.message);
    } catch (e) {
      if (mounted) _showVaultError(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: c.surface,
      appBar: AppBar(
        backgroundColor: c.surface,
        foregroundColor: c.ink1,
        elevation: 0,
        title: Text(
          l10n.vaultTitle,
          style: serif(c, 22, weight: FontWeight.w500),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: l10n.vaultAdd,
            onPressed: () => unawaited(
              showVaultCredentialForm(context, c: c, controller: _controller),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final pending = _controller.pendingRequests;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                if (pending.isNotEmpty) ...[
                  Text(
                    l10n.vaultPendingTitle,
                    style: serif(c, 18, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.vaultPendingHint,
                    style: TextStyle(color: c.ink2, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  for (final request in pending)
                    _PendingRequestCard(
                      c: c,
                      request: request,
                      onFill: () => unawaited(
                        showCredentialRequestDialog(
                          context,
                          c: c,
                          controller: _controller,
                          request: request,
                        ),
                      ),
                      onCancel: () async {
                        try {
                          await _controller.cancelRequest(request);
                        } on BackendException catch (e) {
                          if (context.mounted) _showVaultError(context, e.message);
                        } catch (e) {
                          if (context.mounted) _showVaultError(context, e.toString());
                        }
                      },
                    ),
                  const SizedBox(height: 16),
                ],
                if (_controller.loading && _controller.credentials.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_controller.error != null &&
                    _controller.credentials.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(
                          _controller.error!,
                          style: TextStyle(color: c.danger, fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: () =>
                              unawaited(_controller.loadCredentials()),
                          child: Text(l10n.vaultRetry),
                        ),
                      ],
                    ),
                  )
                else if (_controller.credentials.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.vaultEmpty,
                      style: TextStyle(color: c.ink2, fontSize: 14),
                    ),
                  )
                else
                  for (final credential in _controller.credentials)
                    _CredentialTile(
                      c: c,
                      credential: credential,
                      onReveal: () => unawaited(_reveal(credential)),
                      onEdit: () => unawaited(
                        showVaultCredentialForm(
                          context,
                          c: c,
                          controller: _controller,
                          existing: credential,
                        ),
                      ),
                      onDelete: () => unawaited(_delete(credential)),
                      onEnabled: (enabled) async {
                        try {
                          await _controller.setEnabled(credential, enabled);
                        } on BackendException catch (e) {
                          if (context.mounted) {
                            _showVaultError(context, e.message);
                          }
                        } catch (e) {
                          if (context.mounted) {
                            _showVaultError(context, e.toString());
                          }
                        }
                      },
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PendingRequestCard extends StatelessWidget {
  const _PendingRequestCard({
    required this.c,
    required this.request,
    required this.onFill,
    required this.onCancel,
  });

  final YxPalette c;
  final CredentialRequest request;
  final VoidCallback onFill;
  final Future<void> Function() onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final detail = [
      if (request.siteName.isNotEmpty) request.siteName,
      if (request.url.isNotEmpty) request.url,
      if (request.username.isNotEmpty) request.username,
    ].join(' · ');
    return Card(
      color: c.surfaceSoft,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              request.label,
              style: serif(c, 16, weight: FontWeight.w500),
            ),
            if (detail.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(detail, style: mono(c, 12)),
            ],
            if (request.notes.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                request.notes,
                style: TextStyle(color: c.ink2, fontSize: 13),
              ),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => unawaited(onCancel()),
                  child: Text(l10n.vaultReject),
                ),
                FilledButton(
                  onPressed: onFill,
                  child: Text(l10n.vaultFillAction),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CredentialTile extends StatelessWidget {
  const _CredentialTile({
    required this.c,
    required this.credential,
    required this.onReveal,
    required this.onEdit,
    required this.onDelete,
    required this.onEnabled,
  });

  final YxPalette c;
  final VaultCredential credential;
  final VoidCallback onReveal;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<bool> onEnabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final detail = [
      if (credential.username.isNotEmpty) credential.username,
      if (credential.url.isNotEmpty)
        credential.url
      else if (credential.siteName.isNotEmpty)
        credential.siteName,
    ].join(' · ');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
      decoration: BoxDecoration(
        color: c.surfaceSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  credential.label,
                  style: serif(c, 16, weight: FontWeight.w500),
                ),
              ),
              Text(
                vaultKindLabel(l10n, credential.kind),
                style: mono(c, 11, color: c.character),
              ),
              Switch(value: credential.enabled, onChanged: onEnabled),
            ],
          ),
          if (detail.isNotEmpty) Text(detail, style: mono(c, 12)),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(credential.secretPreview, style: mono(c, 13)),
              const Spacer(),
              TextButton.icon(
                onPressed: onReveal,
                icon: const Icon(Icons.visibility_outlined, size: 18),
                label: Text(l10n.vaultView),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 20),
                tooltip: l10n.vaultEdit,
                onPressed: onEdit,
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                tooltip: l10n.vaultDelete,
                onPressed: onDelete,
              ),
            ],
          ),
          Text(
            credential.enabled ? l10n.vaultEnabledLabel : l10n.vaultDisabledLabel,
            style: TextStyle(color: c.ink3, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

