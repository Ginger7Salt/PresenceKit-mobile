import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../widgets/settings_dialog_widgets.dart';

import 'shell_host.dart';

class ShellConnectionDialogs {
  ShellConnectionDialogs(this.host);
  final ConnectionHost host;
  Future<String?> normalizeBackendBaseUrl(String raw) =>
      host.connectionController.normalizeBaseUrl(raw);

  Future<bool> ensureTrustedBackendOrigin(String normalized) async {
    if (!host.mounted) return false;
    final context = host.context;
    if (await host.connectionController.isAllowedBaseUrl(normalized)) {
      return true;
    }
    final origin = await host.connectionController.normalizeBaseUrl(normalized);
    if (origin == null ||
        !await host.connectionController.canConfirmPrivateCleartextOrigin(
          origin,
        )) {
      return false;
    }
    if (!context.mounted) return false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: host.c.surface,
        scrollable: true,
        title: const Text('Confirm trusted HTTP origin'),
        content: Text(
          'This origin uses cleartext HTTP:\n$origin\n\n'
          'Only continue if you control this exact node and accept that '
          'traffic may be visible on the network.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Trust this exact origin'),
          ),
        ],
      ),
    );
    if (confirmed != true) return false;
    return await host.connectionController.trustCleartextOrigin(origin) &&
        context.mounted;
  }

  Future<bool> changeBackendBaseUrl(String raw) async {
    if (!host.mounted) return false;
    final context = host.context;
    final normalized = await normalizeBackendBaseUrl(raw);
    if (normalized == null) {
      host.setState(
        () => host.backendError = context.l10n.backendInvalidAddress,
      );
      return false;
    }
    if (!await ensureTrustedBackendOrigin(normalized)) {
      if (context.mounted) {
        host.setState(
          () => host.backendError = 'Backend origin was not trusted',
        );
      }
      return false;
    }
    if (normalized == host.backendBaseUrl) return false;

    try {
      await host.connectionController.saveBaseUrl(normalized);
    } catch (error) {
      if (context.mounted) {
        host.setState(() => host.backendError = error.toString());
      }
      return false;
    }
    return true;
  }

  Future<void> openAdminTokenSettings({bool required = false}) async {
    if (!host.mounted) return;
    final context = host.context;
    if (!context.mounted) return;
    final previousToken = host.adminToken;
    final savedToken = await showDialog<String>(
      barrierDismissible: !required,
      context: context,
      builder: (_) => AdminTokenDialog(
        c: host.c,
        required: required,
        onSave: host.connectionController.saveToken,
      ),
    );
    if (savedToken == null || !context.mounted) return;
    final replaced = previousToken.trim() != savedToken.trim();
    if (replaced && previousToken.trim().isNotEmpty) {
      unawaited(
        host.backend
            .deactivateMobile(token: previousToken)
            .then<void>((_) {})
            .catchError((_) {}),
      );
    }
    if (replaced) {
      await host.invalidateIdentity(
        realmChanged: false,
        restartSync: host.hasAdminToken,
      );
    }
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 320), () {
        if (!context.mounted) return;
        Navigator.maybeOf(
          context,
          rootNavigator: true,
        )?.popUntil((route) => route.isFirst);
        if (!replaced) host.setState(() {});
      }),
    );
  }

  Future<void> changeBackgroundNotifications(bool enabled) =>
      host.capabilitySettings.setBackgroundNotifications(enabled);

  Future<void> changeScreenContextUploadEnabled(bool enabled) =>
      host.capabilitySettings.setScreenContextUploadEnabled(enabled);

  Future<void> openBackendSettings() async {
    if (!host.mounted) return;
    final context = host.context;
    final result = await showDialog<BackendSettingsResult>(
      context: context,
      builder: (_) => BackendSettingsDialog(
        c: host.c,
        initialBaseUrl: host.backendBaseUrl,
        initialOwnerUserId: host.ownerUserId,
        normalizeBaseUrl: normalizeBackendBaseUrl,
        isOwnerUserIdValid: host.safeOwnerUserIdPattern.hasMatch,
      ),
    );
    if (result == null || !context.mounted) return;
    var realmChanged = false;
    if (result.ownerUserId != host.ownerUserId) {
      try {
        realmChanged = await host.connectionController.saveOwnerUserId(
          result.ownerUserId,
        );
      } catch (error) {
        if (context.mounted) {
          host.setState(() => host.backendError = error.toString());
        }
        return;
      }
      if (!context.mounted) return;
    }
    final nodeChanged = await changeBackendBaseUrl(result.baseUrl);
    if (!context.mounted) return;
    if (realmChanged || nodeChanged) {
      await host.invalidateIdentity(
        realmChanged: true,
        restartSync: host.hasAdminToken,
      );
    }
  }

  Future<void> openRelaySettings() async {
    if (!host.mounted) return;
    final context = host.context;
    final result = await showDialog<RelaySettingsResult>(
      context: context,
      builder: (_) => RelaySettingsDialog(
        c: host.c,
        initialBaseUrl: host.connectionController.relayBaseUrl,
        initialTopic: host.connectionController.relayTopic,
        initialToken: host.connectionController.relayToken,
        normalizeBaseUrl: normalizeBackendBaseUrl,
        ensureTrustedOrigin: ensureTrustedBackendOrigin,
        isTopicValid: (topic) =>
            host.safeRelayTopicPattern.hasMatch(topic) && topic.length <= 128,
      ),
    );
    if (result == null || !context.mounted) return;
    await host.connectionController.saveRelay(
      baseUrl: result.baseUrl,
      topic: result.topic,
      token: result.token,
    );
  }
}
