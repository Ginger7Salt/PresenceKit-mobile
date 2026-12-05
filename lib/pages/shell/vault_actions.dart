import 'dart:async';

import 'package:flutter/material.dart';

import '../../widgets/vault_form_widgets.dart' show showCredentialRequestDialog;
import '../../widgets/vault_widgets.dart';
import 'shell_host.dart';

/// Shell collaborator for the Credential Vault (PR-4): presents the
/// fill-in dialog when a request arrives while the app is in the
/// foreground, and opens the vault page from settings. Requests that
/// arrive otherwise stay pending and surface as cards at the top of the
/// vault page.
class ShellVaultActions {
  ShellVaultActions(this.host);
  final VaultHost host;
  bool _dialogOpen = false;
  bool _attached = false;

  void attach() {
    if (_attached) return;
    _attached = true;
    host.vaultController.addListener(_onVaultChanged);
  }

  void _onVaultChanged() {
    if (host.vaultController.lastArrived == null) return;
    presentPendingIfAny();
  }

  /// Pop the fill-in dialog for the newest pending request when the app
  /// is foreground and no vault dialog is already showing.
  void presentPendingIfAny() {
    if (_dialogOpen || !host.mounted || !host.isForeground) return;
    final request = host.vaultController.takeLastArrived();
    if (request == null) return;
    _dialogOpen = true;
    unawaited(
      showCredentialRequestDialog(
        host.context,
        c: host.c,
        controller: host.vaultController,
        request: request,
      ).whenComplete(() {
        _dialogOpen = false;
        // A second request may have queued up behind the first dialog.
        presentPendingIfAny();
      }),
    );
  }

  void openVaultPage() {
    Navigator.of(host.context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) =>
            VaultPage(c: host.c, controller: host.vaultController),
      ),
    );
  }
}
