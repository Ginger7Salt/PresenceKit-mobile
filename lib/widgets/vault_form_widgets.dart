import 'dart:async';

import 'package:flutter/material.dart';

import '../controllers/vault_controller.dart';
import '../l10n/l10n.dart';
import '../models/app_models.dart' show YxPalette;
import '../models/backend_exception.dart';
import '../models/vault_models.dart';
import 'common_widgets.dart';

String vaultKindLabel(AppLocalizations l10n, String kind) => switch (kind) {
  'api_key' => l10n.vaultKindApiKey,
  'token' => l10n.vaultKindToken,
  'cookie' => l10n.vaultKindCookie,
  'ssh_key' => l10n.vaultKindSshKey,
  'other' => l10n.vaultKindOther,
  _ => l10n.vaultKindPassword,
};

/// Shared credential form. Used for manual create/edit and for answering a
/// fill-in request (prefilled from the request). The secret field is
/// obscured with an owner-controlled visibility toggle; its text lives
/// only in this dialog's state.
class VaultCredentialForm extends StatefulWidget {
  const VaultCredentialForm({
    super.key,
    required this.c,
    required this.title,
    required this.submitLabel,
    this.initialLabel = '',
    this.initialKind = 'password',
    this.initialSiteName = '',
    this.initialUrl = '',
    this.initialUsername = '',
    this.initialNotes = '',
    this.initialEnabled = true,
    this.secretRequired = true,
    this.showEnabled = true,
    this.onDecline,
    required this.onSubmit,
  });

  final YxPalette c;
  final String title;
  final String submitLabel;
  final String initialLabel;
  final String initialKind;
  final String initialSiteName;
  final String initialUrl;
  final String initialUsername;
  final String initialNotes;
  final bool initialEnabled;
  final bool secretRequired;
  final bool showEnabled;

  /// When set, the secondary action becomes "decline": it runs this
  /// callback (cancelling the request on the backend) before closing.
  /// When null, the secondary action simply closes the dialog and the
  /// request stays pending.
  final Future<void> Function()? onDecline;
  final Future<void> Function({
    required String label,
    required String secretValue,
    required String kind,
    required String siteName,
    required String url,
    required String username,
    required String notes,
    required bool enabled,
  })
  onSubmit;

  @override
  State<VaultCredentialForm> createState() => _VaultCredentialFormState();
}

class _VaultCredentialFormState extends State<VaultCredentialForm> {
  late final TextEditingController _label = TextEditingController(
    text: widget.initialLabel,
  );
  late final TextEditingController _siteName = TextEditingController(
    text: widget.initialSiteName,
  );
  late final TextEditingController _url = TextEditingController(
    text: widget.initialUrl,
  );
  late final TextEditingController _username = TextEditingController(
    text: widget.initialUsername,
  );
  late final TextEditingController _notes = TextEditingController(
    text: widget.initialNotes,
  );
  final TextEditingController _secret = TextEditingController();
  late String _kind = vaultCredentialKinds.contains(widget.initialKind)
      ? widget.initialKind
      : 'password';
  late bool _enabled = widget.initialEnabled;
  bool _showSecret = false;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _label.dispose();
    _siteName.dispose();
    _url.dispose();
    _username.dispose();
    _notes.dispose();
    _secret.dispose();
    super.dispose();
  }

  Future<void> _cancel() async {
    final decline = widget.onDecline;
    if (decline == null) {
      Navigator.of(context).pop(false);
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await decline();
      if (mounted) Navigator.of(context).pop(false);
    } on BackendException catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = e.message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    final label = _label.text.trim();
    final secret = _secret.text;
    if (label.isEmpty || (widget.secretRequired && secret.isEmpty)) {
      setState(() => _error = l10n.vaultRequiredHint);
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.onSubmit(
        label: label,
        secretValue: secret,
        kind: _kind,
        siteName: _siteName.text.trim(),
        url: _url.text.trim(),
        username: _username.text.trim(),
        notes: _notes.text.trim(),
        enabled: _enabled,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on BackendException catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = e.message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = widget.c;
    return AlertDialog(
      title: Text(widget.title, style: serif(c, 19)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _label,
              decoration: InputDecoration(labelText: l10n.vaultFieldLabel),
              textInputAction: TextInputAction.next,
            ),
            DropdownButtonFormField<String>(
              value: _kind,
              decoration: InputDecoration(labelText: l10n.vaultFieldKind),
              items: [
                for (final kind in vaultCredentialKinds)
                  DropdownMenuItem(
                    value: kind,
                    child: Text(vaultKindLabel(l10n, kind)),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _kind = value);
              },
            ),
            TextField(
              controller: _siteName,
              decoration: InputDecoration(labelText: l10n.vaultFieldSite),
              textInputAction: TextInputAction.next,
            ),
            TextField(
              controller: _url,
              decoration: InputDecoration(labelText: l10n.vaultFieldUrl),
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.next,
            ),
            TextField(
              controller: _username,
              decoration: InputDecoration(labelText: l10n.vaultFieldUsername),
              autofillHints: const [AutofillHints.username],
              textInputAction: TextInputAction.next,
            ),
            TextField(
              controller: _secret,
              obscureText: !_showSecret,
              enableSuggestions: false,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l10n.vaultFieldSecret,
                helperText: widget.secretRequired
                    ? null
                    : l10n.vaultSecretUnchangedHint,
                suffixIcon: IconButton(
                  icon: Icon(
                    _showSecret
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _showSecret = !_showSecret),
                ),
              ),
            ),
            TextField(
              controller: _notes,
              decoration: InputDecoration(labelText: l10n.vaultFieldNotes),
              maxLines: 2,
            ),
            if (widget.showEnabled)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.vaultFieldEnabled),
                value: _enabled,
                onChanged: (value) => setState(() => _enabled = value),
              ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: c.danger, fontSize: 13),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => unawaited(_cancel()),
          child: Text(
            widget.onDecline != null ? l10n.vaultReject : l10n.vaultCancel,
          ),
        ),
        FilledButton(
          onPressed: _submitting ? null : () => unawaited(_submit()),
          child: Text(widget.submitLabel),
        ),
      ],
    );
  }
}

/// Create (no [existing]) or edit one credential from the vault page.
Future<void> showVaultCredentialForm(
  BuildContext context, {
  required YxPalette c,
  required VaultController controller,
  VaultCredential? existing,
}) {
  final l10n = context.l10n;
  return showDialog<void>(
    context: context,
    builder: (context) => VaultCredentialForm(
      c: c,
      title: existing == null ? l10n.vaultNewTitle : l10n.vaultEditTitle,
      submitLabel: l10n.vaultSave,
      initialLabel: existing?.label ?? '',
      initialKind: existing?.kind ?? 'password',
      initialSiteName: existing?.siteName ?? '',
      initialUrl: existing?.url ?? '',
      initialUsername: existing?.username ?? '',
      initialNotes: existing?.notes ?? '',
      initialEnabled: existing?.enabled ?? true,
      secretRequired: existing == null,
      onSubmit:
          ({
            required label,
            required secretValue,
            required kind,
            required siteName,
            required url,
            required username,
            required notes,
            required enabled,
          }) async {
            if (existing == null) {
              await controller.createCredential(
                label: label,
                secretValue: secretValue,
                kind: kind,
                siteName: siteName,
                url: url,
                username: username,
                notes: notes,
                enabled: enabled,
              );
            } else {
              await controller.updateCredential(
                existing.credentialId,
                label: label,
                secretValue: secretValue.isEmpty ? null : secretValue,
                kind: kind,
                siteName: siteName,
                url: url,
                username: username,
                notes: notes,
                enabled: enabled,
              );
            }
          },
    ),
  );
}

/// The fill-in dialog for one pending [CredentialRequest]: prefilled with
/// the request's metadata; saving submits with `enabled=true` and the
/// request id, declining cancels the request on the backend.
Future<void> showCredentialRequestDialog(
  BuildContext context, {
  required YxPalette c,
  required VaultController controller,
  required CredentialRequest request,
}) {
  final l10n = context.l10n;
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => VaultCredentialForm(
      c: c,
      title: l10n.vaultRequestTitle,
      submitLabel: l10n.vaultSaveAndEnable,
      initialLabel: request.label,
      initialKind: request.kind,
      initialSiteName: request.siteName,
      initialUrl: request.url,
      initialUsername: request.username,
      initialNotes: request.notes,
      showEnabled: false,
      onDecline: () => controller.cancelRequest(request),
      onSubmit:
          ({
            required label,
            required secretValue,
            required kind,
            required siteName,
            required url,
            required username,
            required notes,
            required enabled,
          }) => controller.submitForRequest(
            request,
            label: label,
            secretValue: secretValue,
            kind: kind,
            siteName: siteName,
            url: url,
            username: username,
            notes: notes,
          ),
    ),
  );
}
