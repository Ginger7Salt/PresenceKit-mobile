import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/app_models.dart';
import '../../widgets/dream_widgets.dart';
import 'shell_host.dart';

class ShellSessionActions {
  ShellSessionActions(this.host);
  final SessionHost host;
  Future<void> wakeFromDream() async {
    if (!host.mounted) return;
    final context = host.context;
    final result = await host.dreamController.wake();
    if (!context.mounted || result == null) return;
    if (result.confirmedClosed) {
      await exitDreamAndRoute(AppRoute.chat, callBackendExit: false);
      return;
    }
    if (!result.retained) return;
    final stay = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          DreamLeaveDialog(c: host.c, retentionText: result.retentionText),
    );
    if (!context.mounted) return;
    if (stay == true) {
      await host.dreamController.resume();
    } else {
      await exitDreamAndRoute(AppRoute.chat);
    }
  }

  Future<void> exitDreamAndRoute(
    AppRoute route, {
    bool callBackendExit = true,
  }) async {
    if (!host.mounted) return;
    final context = host.context;
    final closed = await host.dreamController.exit(
      callBackendExit: callBackendExit,
    );
    if (context.mounted && closed) host.setState(() => host.route = route);
  }

  Future<void> loadPromptAssets() async {
    if (!host.mounted) return;
    final context = host.context;
    if (!host.hasAdminToken) return;
    await host.profileAppearance.loadPromptAssets();
    if (!context.mounted || host.profileAppearance.promptAssetsError != null) {
      return;
    }
    await applyActiveCharacterPresentation(reloadConversation: false);
  }

  Future<void> ensureSessionReadyForRefresh() async {
    if (!host.mounted || !host.hasAdminToken) return;
    final appearance = host.profileAppearance;
    if (appearance.promptAssetsError != null ||
        !appearance.sessionScopeSupported ||
        appearance.currentCharacterId == null) {
      await loadPromptAssets();
      return;
    }
    final charId = appearance.currentCharacterId;
    if (charId != null &&
        (appearance.grantFor(charId) == null ||
            appearance.sessionBindError == 'session_not_found')) {
      await appearance.ensurePresenceSession(charId: charId, force: true);
    }
  }

  Future<void> selectSessionCharacter(String characterId) async {
    if (!host.mounted) return;
    final context = host.context;
    if (!host.hasAdminToken) return;
    await host.profileAppearance.selectSessionCharacter(characterId);
    if (!context.mounted || host.profileAppearance.promptAssetsError != null) {
      return;
    }
    await applyActiveCharacterPresentation();
  }

  Future<void> applyActiveCharacterPresentation({
    bool reloadConversation = true,
  }) async {
    if (!host.mounted) return;
    final context = host.context;
    final switched = await host.profileAppearance
        .applyActiveCharacterPresentation();
    if (!context.mounted) return;
    if (!switched || !reloadConversation || !host.hasAdminToken) return;
    host.dreamController.invalidateLocalSession(clearSettings: false);
    host.diaryController.clear();
    host.gardenController.clear();
    host.invalidateSecondaryViews();
    unawaited(host.diaryController.load());
    unawaited(host.gardenController.load());
    unawaited(host.profileStatusController.load());
    await host.chatController.resetForConnectionChange();
  }
}
