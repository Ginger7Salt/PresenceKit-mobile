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
import '../../services/backend_client.dart';
import '../../widgets/common_widgets.dart';
import 'behavior_test_panels.dart';
import 'diagnostics_cards.dart';
import 'oem_guide_widgets.dart';


class CapabilitySheet extends StatefulWidget {
  const CapabilitySheet({
    super.key,
    required this.c,
    this.controlsOnly = false,
    this.pushCharacter,
    required this.onLoadStatus,
    this.onAmbientChanged,
    this.onLoadAmbientPolicy,
    this.onSaveAmbientPolicy,
    required this.onRequestNotifications,
    required this.onRequestIgnoreBatteryOptimizations,
    required this.onRequestOverlay,
    required this.onRequestAccessibility,
    required this.onRequestDeviceAdmin,
    required this.onRequestActivityRecognition,
    required this.onToggleBackgroundNotifications,
    required this.onToggleScreenContextUpload,
    required this.onTestBackend,
    required this.onPushScreenContext,
    required this.onCaptureScreenContext,
    required this.onPushCapturedScreenContext,
    required this.onPushBehaviorTest,
    required this.onDebugBackgroundDelivery,
    required this.onLoadBehaviorStatus,
    required this.onFetchDiagnostics,
    required this.onTestPhoneControl,
    required this.onEditBackend,
    required this.historyLoaded,
    required this.loadingHistory,
    required this.historyError,
    required this.gardenLoaded,
    required this.loadingGarden,
    required this.gardenError,
    required this.mobileActive,
    required this.pollingMobile,
    required this.mobileError,
    required this.mobileReceivedCount,
    required this.lastMobileContent,
  });

  final YxPalette c;
  final bool controlsOnly;
  final String? Function()? pushCharacter;
  final Future<CapabilityStatus> Function() onLoadStatus;
  final Future<void> Function(String kind, bool enabled)? onAmbientChanged;
  final Future<Map<String, dynamic>> Function()? onLoadAmbientPolicy;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic>, String?)?
  onSaveAmbientPolicy;
  final Future<void> Function() onRequestNotifications;
  final Future<void> Function() onRequestIgnoreBatteryOptimizations;
  final Future<void> Function() onRequestOverlay;
  final Future<void> Function() onRequestAccessibility;
  final Future<void> Function() onRequestDeviceAdmin;
  final Future<void> Function() onRequestActivityRecognition;
  final Future<void> Function(bool enabled) onToggleBackgroundNotifications;
  final Future<void> Function(bool enabled) onToggleScreenContextUpload;
  final Future<void> Function() onTestBackend;
  final Future<void> Function() onPushScreenContext;
  final Future<ScreenContextSnapshot?> Function() onCaptureScreenContext;
  final Future<void> Function(ScreenContextSnapshot snapshot)
  onPushCapturedScreenContext;
  final Future<void> Function(String kind) onPushBehaviorTest;
  final Future<bool> Function({required String content, String? behaviorJson})
  onDebugBackgroundDelivery;
  final Future<BehaviorDecisionStatus> Function() onLoadBehaviorStatus;
  final Future<BackendDiagnostics> Function() onFetchDiagnostics;
  final Future<PhoneControlDebugResult> Function(String task)
  onTestPhoneControl;
  final VoidCallback onEditBackend;
  final bool historyLoaded;
  final bool loadingHistory;
  final String? historyError;
  final bool gardenLoaded;
  final bool loadingGarden;
  final String? gardenError;
  final bool mobileActive;
  final bool pollingMobile;
  final String? mobileError;
  final int mobileReceivedCount;
  final String? lastMobileContent;

  @override
  State<CapabilitySheet> createState() => _CapabilitySheetState();
}

class _CapabilitySheetState extends State<CapabilitySheet>
    with WidgetsBindingObserver {
  late Future<CapabilityStatus> _statusFuture;
  ScreenContextSnapshot? _screenSnapshot;
  BehaviorDecisionStatus? _behaviorStatus;
  String? _behaviorStatusError;
  bool _loadingBehaviorStatus = false;
  BackendDiagnostics? _diagnostics;
  String? _diagnosticsError;
  bool _loadingDiagnostics = false;
  bool _acting = false;
  bool _developerDiagnostics = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _statusFuture = widget.onLoadStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh();
    }
  }

  void _refresh() {
    if (!mounted) return;
    setState(() => _statusFuture = widget.onLoadStatus());
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_acting) return;
    setState(() => _acting = true);
    try {
      await action();
    } finally {
      if (mounted) {
        setState(() => _acting = false);
        _refresh();
      }
    }
  }

  Future<void> _captureScreenContext() async {
    if (_acting) return;
    setState(() => _acting = true);
    try {
      final snapshot = await widget.onCaptureScreenContext();
      if (mounted) setState(() => _screenSnapshot = snapshot);
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _pushCapturedScreenContext() async {
    final snapshot = _screenSnapshot;
    if (snapshot == null || _acting) return;
    await _run(() => widget.onPushCapturedScreenContext(snapshot));
  }

  Future<void> _loadBehaviorStatus() async {
    if (_loadingBehaviorStatus) return;
    setState(() {
      _loadingBehaviorStatus = true;
      _behaviorStatusError = null;
    });
    try {
      final status = await widget.onLoadBehaviorStatus();
      if (mounted) setState(() => _behaviorStatus = status);
    } on BackendException catch (e) {
      if (mounted) setState(() => _behaviorStatusError = e.message);
    } catch (e) {
      if (mounted) setState(() => _behaviorStatusError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingBehaviorStatus = false);
    }
  }

  Future<void> _loadDiagnostics() async {
    if (_loadingDiagnostics) return;
    setState(() {
      _loadingDiagnostics = true;
      _diagnosticsError = null;
    });
    try {
      final d = await widget.onFetchDiagnostics();
      if (mounted) setState(() => _diagnostics = d);
    } on BackendException catch (e) {
      if (mounted) setState(() => _diagnosticsError = e.message);
    } catch (e) {
      if (mounted) setState(() => _diagnosticsError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingDiagnostics = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.surfaceEdge)),
      ),
      child: FutureBuilder<CapabilityStatus>(
        future: _statusFuture,
        builder: (context, snapshot) {
          final status = snapshot.data;
          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.ink4.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Row(
                    children: [
                      Icon(Icons.health_and_safety_outlined, color: c.ink2),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.controlsOnly
                              ? context.l10n.settingsPermissionsTitle
                              : context.l10n.capabilityTitle,
                          style: serif(c, 22, weight: FontWeight.w500),
                        ),
                      ),
                      YxIconButton(
                        c: c,
                        icon: Icons.refresh_rounded,
                        onPressed: _acting ? () {} : _refresh,
                        tooltip: context.l10n.capabilityRefreshTooltip,
                      ),
                      const SizedBox(width: 8),
                      YxIconButton(
                        c: c,
                        icon: Icons.close_rounded,
                        onPressed: () => Navigator.pop(context),
                        tooltip: context.l10n.closeTooltip,
                      ),
                    ],
                  ),
                ),
                if (snapshot.connectionState == ConnectionState.waiting &&
                    status == null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 30, 16, 42),
                    child: Column(
                      children: [
                        CircularProgressIndicator(color: c.character),
                        const SizedBox(height: 14),
                        Text(
                          context.l10n.capabilityLoading,
                          style: mono(c, 12),
                        ),
                      ],
                    ),
                  )
                else if (status == null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    child: Text(
                      context.l10n.capabilityUnavailable,
                      style: serif(c, 14),
                    ),
                  )
                else ...[
                  CapabilityRow(
                    c: c,
                    icon: Icons.notifications_active_outlined,
                    title: context.l10n.capabilityNotificationTitle,
                    subtitle: context.l10n.capabilityNotificationSubtitle,
                    enabled: status.notificationsEnabled,
                    actionLabel: status.notificationsEnabled
                        ? context.l10n.enabledStatus
                        : context.l10n.enableAction,
                    onPressed:
                        !widget.controlsOnly || status.notificationsEnabled
                        ? null
                        : () => _run(widget.onRequestNotifications),
                  ),
                  CapabilityRow(
                    c: c,
                    icon: Icons.battery_saver_outlined,
                    title: context.l10n.capabilityBatteryTitle,
                    subtitle: status.ignoringBatteryOptimizations
                        ? context.l10n.capabilityBatteryEnabled
                        : context.l10n.capabilityBatteryDisabled,
                    enabled: status.ignoringBatteryOptimizations,
                    actionLabel: status.ignoringBatteryOptimizations
                        ? context.l10n.authorizedStatus
                        : context.l10n.authorizeAction,
                    onPressed:
                        !widget.controlsOnly ||
                            status.ignoringBatteryOptimizations
                        ? null
                        : () =>
                              _run(widget.onRequestIgnoreBatteryOptimizations),
                  ),
                  if (widget.controlsOnly)
                    OemBackgroundGuide(c: c, appDisplayName: appDisplayName),
                  CapabilityRow(
                    c: c,
                    icon: Icons.picture_in_picture_alt_outlined,
                    title: context.l10n.capabilityOverlayTitle,
                    subtitle: _overlaySubtitle(status),
                    // 权限已授予不等于弹窗一定成功：部分厂商 ROM 会在实际弹出时
                    // 才拦截，因此这里同时看权限位和最近一次弹窗失败记录。
                    enabled:
                        status.overlayEnabled &&
                        status.overlayErrorStatus.lastError == null,
                    actionLabel: status.overlayEnabled
                        ? context.l10n.enabledStatus
                        : context.l10n.configureAction,
                    onPressed: !widget.controlsOnly || status.overlayEnabled
                        ? null
                        : () => _run(widget.onRequestOverlay),
                  ),
                  CapabilityRow(
                    c: c,
                    icon: Icons.accessibility_new_rounded,
                    title: context.l10n.capabilityAccessibilityTitle,
                    subtitle: context.l10n.capabilityAccessibilitySubtitle,
                    enabled: status.accessibilityEnabled,
                    actionLabel: status.accessibilityEnabled
                        ? context.l10n.enabledStatus
                        : context.l10n.configureAction,
                    onPressed:
                        !widget.controlsOnly || status.accessibilityEnabled
                        ? null
                        : () => _run(widget.onRequestAccessibility),
                  ),
                  if (widget.onAmbientChanged != null)
                    AmbientPermissions(
                      c: c,
                      onChanged: widget.onAmbientChanged!,
                      readOnly: !widget.controlsOnly,
                    ),
                  if (widget.onLoadAmbientPolicy != null &&
                      widget.onSaveAmbientPolicy != null)
                    PhoneAmbientSettings(
                      c: c,
                      readOnly: !widget.controlsOnly,
                      load: widget.onLoadAmbientPolicy!,
                      save: widget.onSaveAmbientPolicy!,
                    ),
                  CapabilityRow(
                    c: c,
                    icon: Icons.directions_walk_rounded,
                    title: context.l10n.capabilityActivityRecognitionTitle,
                    subtitle: status.activityRecognitionEnabled
                        ? context.l10n.capabilityActivityRecognitionEnabled
                        : context.l10n.capabilityActivityRecognitionDisabled,
                    enabled: status.activityRecognitionEnabled,
                    actionLabel: status.activityRecognitionEnabled
                        ? context.l10n.enabledStatus
                        : context.l10n.authorizeAction,
                    onPressed:
                        !widget.controlsOnly ||
                            status.activityRecognitionEnabled
                        ? null
                        : () => _run(widget.onRequestActivityRecognition),
                  ),
                  if (!widget.controlsOnly)
                    ScreenObservationSettings(
                      c: c,
                      accessibilityEnabled: status.accessibilityEnabled,
                      readOnly: true,
                    ),
                  CapabilityRow(
                    c: c,
                    icon: Icons.visibility_outlined,
                    title: context.l10n.capabilityScreenContextTitle,
                    subtitle: status.screenContextUploadEnabled
                        ? context.l10n.capabilityScreenContextEnabled
                        : context.l10n.capabilityScreenContextDisabled,
                    enabled: status.screenContextUploadEnabled,
                    actionLabel: status.screenContextUploadEnabled
                        ? context.l10n.enabledStatus
                        : context.l10n.disabledStatus,
                    trailing: !widget.controlsOnly
                        ? null
                        : Switch(
                            value: status.screenContextUploadEnabled,
                            onChanged: _acting
                                ? null
                                : (value) => _run(
                                    () => widget.onToggleScreenContextUpload(
                                      value,
                                    ),
                                  ),
                          ),
                  ),
                  if (widget.controlsOnly)
                    DeveloperDiagnosticsToggle(
                      c: c,
                      enabled: _developerDiagnostics,
                      onChanged: (value) =>
                          setState(() => _developerDiagnostics = value),
                    ),
                  if (widget.controlsOnly && widget.pushCharacter != null) ...[
                    FcmPushSettings(
                      c: c,
                      key: ValueKey(status.backgroundNotificationsEnabled),
                      character: widget.pushCharacter!,
                      onChanged: (enabled) =>
                          enabled && status.backgroundNotificationsEnabled
                          ? _run(
                              () =>
                                  widget.onToggleBackgroundNotifications(false),
                            )
                          : _run(() async {}),
                    ),
                    SettingsRow(
                      c: c,
                      title: context.l10n.fcmCompatibilityTitle,
                      subtitle: context.l10n.fcmCompatibilityDescription,
                      child: Switch(
                        value: status.backgroundNotificationsEnabled,
                        onChanged: _acting
                            ? null
                            : (value) => _run(
                                () => widget.onToggleBackgroundNotifications(
                                  value,
                                ),
                              ),
                      ),
                    ),
                  ],
                  if (widget.controlsOnly && _developerDiagnostics) ...[
                    ScreenContextDebugCard(
                      c: c,
                      snapshot: _screenSnapshot,
                      acting: _acting,
                      enabled: status.accessibilityEnabled,
                      uploadEnabled: status.screenContextUploadEnabled,
                      onCapture: _captureScreenContext,
                      onPush: _pushCapturedScreenContext,
                    ),
                    BehaviorTestPanel(
                      c: c,
                      acting: _acting,
                      onTest: (kind) =>
                          _run(() => widget.onPushBehaviorTest(kind)),
                    ),
                    PhoneControlTestPanel(
                      c: c,
                      onTest: widget.onTestPhoneControl,
                    ),
                    BackgroundDeliveryTestPanel(
                      c: c,
                      acting: _acting,
                      onTest: (kind) => _run(() async {
                        final spec = BackgroundDeliveryTestSpec.forKind(
                          kind,
                          context.l10n,
                        );
                        await widget.onDebugBackgroundDelivery(
                          content: spec.content,
                          behaviorJson: spec.behaviorJson,
                        );
                      }),
                    ),
                    BehaviorDecisionDebugCard(
                      c: c,
                      status: _behaviorStatus,
                      error: _behaviorStatusError,
                      loading: _loadingBehaviorStatus,
                      onRefresh: _loadBehaviorStatus,
                    ),
                  ],
                  CapabilityRow(
                    c: c,
                    icon: Icons.screen_lock_portrait_outlined,
                    title: context.l10n.capabilityDeviceAdminTitle,
                    subtitle: context.l10n.capabilityDeviceAdminSubtitle,
                    enabled: status.deviceAdminEnabled,
                    actionLabel: status.deviceAdminEnabled
                        ? context.l10n.enabledStatus
                        : context.l10n.authorizeAction,
                    onPressed: !widget.controlsOnly || status.deviceAdminEnabled
                        ? null
                        : () => _run(widget.onRequestDeviceAdmin),
                  ),
                  if (!widget.controlsOnly) ...[
                    CapabilityRow(
                      c: c,
                      icon: Icons.sync_lock_outlined,
                      title: context.l10n.capabilityBackgroundServiceTitle,
                      subtitle: _backgroundServiceSubtitle(status),
                      enabled: status.backgroundNotificationsEnabled,
                      actionLabel: status.backgroundNotificationsEnabled
                          ? context.l10n.switchEnabledStatus
                          : context.l10n.disabledStatus,
                      trailing: !widget.controlsOnly
                          ? null
                          : Switch(
                              value: status.backgroundNotificationsEnabled,
                              onChanged: _acting
                                  ? null
                                  : (value) => _run(
                                      () => widget
                                          .onToggleBackgroundNotifications(
                                            value,
                                          ),
                                    ),
                            ),
                    ),
                    SyncStatusSection(c: c, sheet: widget),
                    CapabilityRow(
                      c: c,
                      icon: Icons.cell_tower_outlined,
                      title: context.l10n.capabilityRelayTitle,
                      subtitle: _relayConnectionSubtitle(status),
                      enabled:
                          status.relayConnectionStatus.displayStatus ==
                          RelayDisplayStatus.connected,
                      actionLabel: _relayConnectionLabel(
                        status.relayConnectionStatus,
                      ),
                      trailing: _relayStatusPill(
                        c,
                        status.relayConnectionStatus,
                      ),
                    ),
                    CapabilityRow(
                      c: c,
                      icon: Icons.notifications_paused_outlined,
                      title: context.l10n.capabilityGateTitle,
                      subtitle: _notificationGateSubtitle(status),
                      enabled: status.notificationGateStatus.testModeEnabled,
                      actionLabel: status.notificationGateStatus.testModeEnabled
                          ? context.l10n.testingStatus
                          : context.l10n.normalStatus,
                    ),
                    CapabilityRow(
                      c: c,
                      icon: Icons.hub_outlined,
                      title: context.l10n.capabilityBackendTitle,
                      subtitle: _backendCapabilitySubtitle(status),
                      enabled: status.backendReachable,
                      actionLabel: status.backendBusy
                          ? context.l10n.detectingStatus
                          : status.backendReachable
                          ? context.l10n.connectedStatus
                          : context.l10n.detectAction,
                      trailing: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          YxStatusPill(
                            c: c,
                            enabled: status.backendReachable,
                            waiting: status.backendBusy,
                            enabledLabel: context.l10n.connectedStatus,
                            disabledLabel: context.l10n.notConnectedStatus,
                          ),
                          YxIconButton(
                            c: c,
                            icon: Icons.wifi_tethering_rounded,
                            onPressed: _acting
                                ? () {}
                                : () => _run(widget.onTestBackend),
                            tooltip:
                                context.l10n.capabilityDetectBackendTooltip,
                            size: 30,
                          ),
                        ],
                      ),
                    ),
                    BackendDiagnosticsCard(
                      c: c,
                      diagnostics: _diagnostics,
                      error: _diagnosticsError,
                      loading: _loadingDiagnostics,
                      onRefresh: _loadDiagnostics,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: c.surfaceSoft,
                          border: Border.all(color: c.ink4),
                        ),
                        child: Text(
                          status.backendError != null
                              ? context.l10n.capabilityBackendLastError(
                                  status.backendError!,
                                )
                              : context.l10n.capabilityBackendNotice,
                          style: serif(
                            c,
                            13,
                            color: c.ink2,
                          ).copyWith(fontStyle: FontStyle.italic),
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  String _backgroundServiceSubtitle(CapabilityStatus status) {
    final poll = status.backgroundPollStatus;
    final heartbeat = poll.lastPollAt == null
        ? context.l10n.capabilityLastPollNone
        : context.l10n.capabilityLastPoll(
            _formatCapabilityTime(poll.lastPollAt!),
          );
    final error = poll.lastError == null
        ? context.l10n.capabilityLastErrorNone
        : context.l10n.capabilityLastError(poll.lastError!);
    final service = status.backgroundServiceRunning
        ? context.l10n.capabilityNativeRelayRunning
        : context.l10n.capabilityNativeRelayStopped;
    final pending = poll.pendingCount == null || poll.pendingLimit == null
        ? ''
        : '\n${context.l10n.capabilityPendingDelivery(poll.pendingCount!, poll.pendingLimit!)}';
    return '$service。\n$heartbeat / $error$pending';
  }

  String _notificationGateSubtitle(CapabilityStatus status) {
    return context.l10n.capabilityNotificationDeliveryPolicy;
  }

  String _overlaySubtitle(CapabilityStatus status) {
    final base = context.l10n.capabilityOverlaySubtitle;
    final overlayError = status.overlayErrorStatus;
    if (overlayError.lastError == null) return base;
    final at = overlayError.lastErrorAt == null
        ? ''
        : '（${_formatCapabilityTime(overlayError.lastErrorAt!)}）';
    return context.l10n.capabilityOverlayLastError(
      base,
      at,
      overlayError.lastError!,
    );
  }

  String _relayConnectionLabel(RelayConnectionStatus relay) {
    return switch (relay.displayStatus) {
      RelayDisplayStatus.connected => context.l10n.relayConnected,
      RelayDisplayStatus.connecting => context.l10n.relayConnecting,
      RelayDisplayStatus.stopped => context.l10n.relayStopped,
      RelayDisplayStatus.error => context.l10n.relayError,
      RelayDisplayStatus.unconfigured => context.l10n.relayUnconfigured,
    };
  }

  /// 与 [_relayConnectionLabel] 同源：状态指示灯必须显示同一个五态文案，
  /// 不能各自从 connectionStatus/心跳时间独立派生，否则左右会互相矛盾。
  Widget _relayStatusPill(YxPalette c, RelayConnectionStatus relay) {
    final label = _relayConnectionLabel(relay);
    return YxStatusPill(
      c: c,
      enabled: relay.displayStatus == RelayDisplayStatus.connected,
      waiting: relay.displayStatus == RelayDisplayStatus.connecting,
      enabledLabel: label,
      disabledLabel: label,
      waitingLabel: label,
    );
  }

  String _relayConnectionSubtitle(CapabilityStatus status) {
    final relay = status.relayConnectionStatus;
    final delivered = relay.lastDeliveredAt == null
        ? context.l10n.capabilitySignalNone
        : context.l10n.capabilitySignalTime(
            _formatCapabilityTime(relay.lastDeliveredAt!),
          );
    final heartbeat = relay.lastHeartbeatAt == null
        ? context.l10n.capabilityHeartbeatNone
        : context.l10n.capabilityHeartbeatTime(
            _formatCapabilityTime(relay.lastHeartbeatAt!),
          );
    final error = relay.lastError == null
        ? ''
        : context.l10n.capabilityRelayLastError(relay.lastError!);
    final configurationHint = relay.lastDeliveredAt == null
        ? context.l10n.capabilityRelayConfigWarning
        : '';
    return '${_relayConnectionLabel(relay)}；$delivered / $heartbeat$error$configurationHint';
  }

  String _formatCapabilityTime(DateTime value) {
    final local = value.toLocal();
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
  }

  String _backendCapabilitySubtitle(CapabilityStatus status) {
    final uri = Uri.tryParse(status.backendBaseUrl);
    final host = uri?.host ?? '';
    final needsReverse = host == '127.0.0.1' || host == 'localhost';
    if (needsReverse) {
      return context.l10n.capabilityLoopbackHint(status.backendBaseUrl);
    }
    return context.l10n.capabilityRemoteHint(status.backendBaseUrl);
  }
}
