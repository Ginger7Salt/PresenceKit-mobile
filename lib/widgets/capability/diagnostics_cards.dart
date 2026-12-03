// Capability widget split from capability_widgets.dart (Phase 3). Class
// bodies are verbatim; four sheet-internal private widgets were renamed
// public because Dart privates cannot cross libraries.

import 'dart:async';
import 'package:flutter/material.dart';
import '../screen_observation_settings.dart';
import '../fcm_push_settings.dart';
import '../ambient_permissions.dart';
import '../phone_ambient_settings.dart';
import '../settings_editor_widgets.dart';
import '../../app_constants.dart';
import '../../models/app_models.dart';
import '../../models/background_status.dart';
import '../../models/capability_status.dart';
import '../../l10n/l10n.dart';
import '../../models/screen_context.dart';
import '../../widgets/common_widgets.dart';
import 'capability_sheet.dart';

class SyncStatusSection extends StatelessWidget {
  const SyncStatusSection({required this.c, required this.sheet});

  final YxPalette c;
  final CapabilitySheet sheet;

  String _state({
    required AppLocalizations l10n,
    required bool loading,
    required bool ready,
    required String? error,
  }) {
    if (loading) return l10n.readingStatus;
    if (error != null) return l10n.failedStatus(error);
    return ready ? l10n.syncedStatus : l10n.pendingSyncStatus;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final mobileState = sheet.pollingMobile
        ? l10n.pollingStatus
        : sheet.mobileError != null
        ? l10n.failedStatus(sheet.mobileError!)
        : sheet.mobileActive
        ? l10n.activatedStatus
        : l10n.pendingActivationStatus;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.syncStatusTitle,
            style: serif(c, 15, weight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.syncChatStatus(
              _state(
                l10n: l10n,
                loading: sheet.loadingHistory,
                ready: sheet.historyLoaded,
                error: sheet.historyError,
              ),
            ),
            style: mono(c, 11, color: c.ink2),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.syncGardenStatus(
              _state(
                l10n: l10n,
                loading: sheet.loadingGarden,
                ready: sheet.gardenLoaded,
                error: sheet.gardenError,
              ),
            ),
            style: mono(c, 11, color: c.ink2),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.syncMobileStatus(
              mobileState,
              sheet.mobileReceivedCount > 0
                  ? l10n.syncReceivedSuffix(sheet.mobileReceivedCount)
                  : '',
            ),
            style: mono(c, 11, color: c.ink2),
          ),
          if (sheet.lastMobileContent != null) ...[
            const SizedBox(height: 4),
            Text(
              l10n.syncLatestMessage(sheet.lastMobileContent!),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: mono(c, 11, color: c.ink2),
            ),
          ],
        ],
      ),
    );
  }
}

class ScreenContextDebugCard extends StatelessWidget {
  const ScreenContextDebugCard({
    super.key,
    required this.c,
    required this.snapshot,
    required this.acting,
    required this.enabled,
    required this.uploadEnabled,
    required this.onCapture,
    required this.onPush,
  });

  final YxPalette c;
  final ScreenContextSnapshot? snapshot;
  final bool acting;
  final bool enabled;
  final bool uploadEnabled;
  final VoidCallback onCapture;
  final VoidCallback onPush;

  @override
  Widget build(BuildContext context) {
    final snap = snapshot;
    final label = snap == null
        ? context.l10n.screenSnapshotEmpty
        : [
            if (snap.appLabel.isNotEmpty) snap.appLabel,
            if (snap.packageName.isNotEmpty) snap.packageName,
          ].join(' · ');
    final visible = snap?.visibleText.take(8).join(' / ') ?? '';
    final clickable = snap?.clickableText.take(6).join(' / ') ?? '';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: c.surfaceSoft,
        border: Border(bottom: BorderSide(color: c.surfaceEdge)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.manage_search_rounded, color: c.ink2, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.l10n.screenDebugTitle,
                  style: serif(c, 16, weight: FontWeight.w500),
                ),
              ),
              OutlinedButton.icon(
                onPressed: enabled && !acting ? onCapture : null,
                icon: const Icon(Icons.search_rounded, size: 16),
                label: Text(context.l10n.readAction),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed:
                    enabled &&
                        uploadEnabled &&
                        !acting &&
                        snap != null &&
                        !snap.isBlocked
                    ? onPush
                    : null,
                icon: const Icon(Icons.upload_rounded, size: 16),
                label: Text(context.l10n.pushAction),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(label, style: mono(c, 11, color: c.ink2)),
          if (snap?.isBlocked == true) ...[
            const SizedBox(height: 4),
            Text(
              'Sensitive screen filtered locally: ${snap!.blockedReason}',
              style: mono(c, 10.5, color: c.danger),
            ),
          ],
          if (snap?.windowTitle.isNotEmpty == true) ...[
            const SizedBox(height: 4),
            Text(
              context.l10n.screenWindow(snap!.windowTitle),
              style: mono(c, 10.5, color: c.ink3),
            ),
          ],
          if (visible.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              context.l10n.screenVisible(visible),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: mono(c, 10.5, color: c.ink3),
            ),
          ],
          if (clickable.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              context.l10n.screenClickable(clickable),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: mono(c, 10.5, color: c.ink3),
            ),
          ],
        ],
      ),
    );
  }
}

class BehaviorDecisionDebugCard extends StatelessWidget {
  const BehaviorDecisionDebugCard({
    super.key,
    required this.c,
    required this.status,
    required this.error,
    required this.loading,
    required this.onRefresh,
  });

  final YxPalette c;
  final BehaviorDecisionStatus? status;
  final String? error;
  final bool loading;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final s = status;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: c.surfaceSoft,
        border: Border(bottom: BorderSide(color: c.surfaceEdge)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.rule_folder_outlined, color: c.ink2, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.l10n.behaviorDecisionTitle,
                  style: serif(c, 16, weight: FontWeight.w500),
                ),
              ),
              OutlinedButton.icon(
                onPressed: loading ? null : onRefresh,
                icon: loading
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, size: 16),
                label: Text(context.l10n.refreshAction),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (error != null)
            Text(
              context.l10n.readFailedMessage(error!),
              style: mono(c, 10.5, color: c.danger),
            )
          else if (s == null)
            Text(
              context.l10n.behaviorDecisionEmpty,
              style: mono(c, 10.5, color: c.ink3),
            )
          else ...[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                YxTag(
                  c: c,
                  text: s.sent ? 'SENT' : s.stage.toUpperCase(),
                  variant: s.sent ? 'ok' : 'warn',
                ),
                if (s.score != null) YxTag(c: c, text: 'score ${s.score}'),
                if (s.risk != null) YxTag(c: c, text: 'risk ${s.risk}'),
                if (s.behaviorKind.isNotEmpty)
                  YxTag(c: c, text: s.behaviorKind, variant: 'warm'),
                if (s.behaviorId.isNotEmpty) YxTag(c: c, text: s.behaviorId),
              ],
            ),
            const SizedBox(height: 8),
            _line(
              context.l10n.fieldTime,
              s.ts == null ? context.l10n.notRunStatus : s.timeLabel,
            ),
            _line(context.l10n.fieldReason, s.reason),
            if (s.eventType.isNotEmpty)
              _line(context.l10n.fieldEvent, s.eventType),
            if (s.focusApp.isNotEmpty) _line(context.l10n.fieldApp, s.focusApp),
            if (s.narrative.isNotEmpty)
              _line(context.l10n.fieldNarrative, s.narrative),
            if (s.screenTextHint.isNotEmpty)
              _line(context.l10n.fieldScreen, s.screenTextHint),
            if (s.replyPreview.isNotEmpty)
              _line(context.l10n.fieldReply, s.replyPreview),
          ],
        ],
      ),
    );
  }

  Widget _line(String label, String value) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Text(
        '$label：$value',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: mono(c, 10.5, color: c.ink3),
      ),
    );
  }
}

class DeveloperDiagnosticsToggle extends StatelessWidget {
  const DeveloperDiagnosticsToggle({
    required this.c,
    required this.enabled,
    required this.onChanged,
  });

  final YxPalette c;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.surfaceEdge)),
      ),
      child: Row(
        children: [
          Icon(Icons.developer_mode_outlined, color: c.ink2, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.capabilityDeveloperDiagnosticsTitle,
                  style: serif(c, 15, weight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  context.l10n.capabilityDeveloperDiagnosticsSubtitle,
                  style: mono(c, 10.5, color: c.ink3),
                ),
              ],
            ),
          ),
          Switch(value: enabled, onChanged: onChanged),
        ],
      ),
    );
  }
}

class BackendDiagnosticsCard extends StatelessWidget {
  const BackendDiagnosticsCard({
    super.key,
    required this.c,
    required this.diagnostics,
    required this.error,
    required this.loading,
    required this.onRefresh,
  });

  final YxPalette c;
  final BackendDiagnostics? diagnostics;
  final String? error;
  final bool loading;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final d = diagnostics;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.surfaceEdge)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.storage_outlined, color: c.ink2, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.l10n.backendDiagnosticsTitle,
                  style: serif(c, 16, weight: FontWeight.w500),
                ),
              ),
              OutlinedButton.icon(
                onPressed: loading ? null : onRefresh,
                icon: loading
                    ? SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: c.character,
                        ),
                      )
                    : const Icon(Icons.refresh_rounded, size: 16),
                label: Text(context.l10n.readAction),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (error != null)
            Text(
              context.l10n.readFailedMessage(error!),
              style: mono(c, 10.5, color: c.danger),
            )
          else if (d == null)
            Text(
              context.l10n.backendDiagnosticsEmpty,
              style: mono(c, 10.5, color: c.ink3),
            )
          else ...[
            // ── 最重要：后端节点 + 数据目录 ────────────────────────────
            _highlightRow(
              label: context.l10n.diagnosticBackendNode,
              value: d.backendBase,
              highlight: false,
            ),
            if (d.dataPathForbidden)
              _infoRow(
                context.l10n.diagnosticDataPath,
                context.l10n.diagnosticNoPermission,
              )
            else if (d.dataPathError != null)
              _errorRow(
                context,
                context.l10n.diagnosticDataPath,
                d.dataPathError!,
              )
            else
              _highlightRow(
                label: context.l10n.diagnosticDataPath,
                value: d.dataPath ?? '—',
                highlight: d.dataPathIsSandbox,
                highlightSuffix: d.dataPathIsSandbox
                    ? context.l10n.sandboxSuffix
                    : null,
              ),
            const SizedBox(height: 6),
            // ── 模型 ─────────────────────────────────────────────────────
            if (d.statusSummaryError != null)
              _errorRow(
                context,
                context.l10n.diagnosticModel,
                d.statusSummaryError!,
              )
            else if (d.statusSummary != null) ...[
              if (d.statusSummary!.llmModel != null)
                _infoRow(
                  context.l10n.diagnosticModel,
                  [
                    d.statusSummary!.llmModel!,
                    if (d.statusSummary!.llmProvider != null)
                      d.statusSummary!.llmProvider!,
                  ].join(' · '),
                ),
              if (d.statusSummary!.shortTermRounds != null)
                _infoRow(
                  context.l10n.diagnosticShortTermRounds,
                  '${d.statusSummary!.shortTermRounds}',
                ),
            ],
            // ── 角色卡 ───────────────────────────────────────────────────
            if (d.activeCharacterError != null)
              _errorRow(
                context,
                context.l10n.diagnosticCharacterCard,
                d.activeCharacterError!,
              )
            else if (d.activeCharacter != null)
              _infoRow(
                context.l10n.diagnosticCharacterCard,
                d.activeCharacter!.display,
              ),
            // ── 世界书 / 破限 ────────────────────────────────────────────
            if (d.lorebookError != null)
              _errorRow(
                context,
                context.l10n.diagnosticLorebook,
                d.lorebookError!,
              )
            else if (d.lorebookCount != null)
              _infoRow(
                context.l10n.diagnosticLorebook,
                context.l10n.diagnosticEntries(d.lorebookCount ?? 0),
              ),
            if (d.jailbreakError != null)
              _errorRow(
                context,
                context.l10n.diagnosticJailbreak,
                d.jailbreakError!,
              )
            else if (d.jailbreakCount != null)
              _infoRow(
                context.l10n.diagnosticJailbreak,
                context.l10n.diagnosticEntries(d.jailbreakCount ?? 0),
              ),
            // ── 梦境配置 ─────────────────────────────────────────────────
            if (d.dreamSettingsError != null)
              _errorRow(
                context,
                context.l10n.diagnosticDream,
                d.dreamSettingsError!,
              )
            else if (d.dreamSettings != null) ...[
              _infoRow(
                context.l10n.diagnosticDreamLorebook,
                d.dreamSettings!.enableDreamLorebook == true
                    ? context.l10n.enabledShortStatus
                    : context.l10n.disabledShortStatus,
              ),
              if (d.dreamSettings!.worldLayer != null)
                _infoRow(
                  context.l10n.diagnosticDreamLayer,
                  d.dreamSettings!.worldLayer!,
                ),
              if (d.dreamSettings!.jailbreakPreset != null)
                _infoRow(
                  context.l10n.diagnosticDreamJailbreak,
                  d.dreamSettings!.jailbreakPreset!,
                ),
            ],
            // ── 手机自动化（phone_control）只读状态 ─────────────────────────
            if (d.phoneControlStatusError != null)
              _errorRow(
                context,
                context.l10n.diagnosticPhoneControlTool,
                d.phoneControlStatusError!,
              )
            else if (d.phoneControlStatus != null) ...[
              _infoRow(
                context.l10n.diagnosticPhoneControlTool,
                d.phoneControlStatus!.toolEnabled
                    ? context.l10n.enabledShortStatus
                    : context.l10n.disabledShortStatus,
                danger: !d.phoneControlStatus!.toolEnabled,
              ),
              _infoRow(
                context.l10n.diagnosticPhoneControlVision,
                d.phoneControlStatus!.visionConfigured
                    ? context.l10n.enabledShortStatus
                    : context.l10n.disabledShortStatus,
                danger: !d.phoneControlStatus!.visionConfigured,
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _highlightRow({
    required String label,
    required String value,
    required bool highlight,
    String? highlightSuffix,
  }) {
    final color = highlight ? c.danger : c.ink2;
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: RichText(
        text: TextSpan(
          style: mono(c, 11, color: c.ink3),
          children: [
            TextSpan(
              text: '$label：',
              style: mono(c, 11, color: c.ink3),
            ),
            TextSpan(
              text: value,
              style: mono(
                c,
                11,
                color: color,
                weight: highlight ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
            if (highlightSuffix != null)
              TextSpan(
                text: highlightSuffix,
                style: mono(c, 11, color: c.danger, weight: FontWeight.w700),
              ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value, {bool danger = false}) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Text(
        '$label：$value',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: mono(c, 10.5, color: danger ? c.danger : c.ink3),
      ),
    );
  }

  Widget _errorRow(BuildContext context, String label, String message) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Text(
        context.l10n.diagnosticReadError(label, message),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: mono(c, 10.5, color: c.danger),
      ),
    );
  }
}
