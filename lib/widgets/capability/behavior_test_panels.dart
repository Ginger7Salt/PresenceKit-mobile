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

class BehaviorTestPanel extends StatelessWidget {
  const BehaviorTestPanel({
    super.key,
    required this.c,
    required this.acting,
    required this.onTest,
  });

  final YxPalette c;
  final bool acting;
  final ValueChanged<String> onTest;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.surfaceEdge)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bolt_outlined, color: c.ink2, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.l10n.behaviorTestTitle,
                  style: serif(c, 16, weight: FontWeight.w500),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            context.l10n.behaviorTestDescription,
            style: mono(c, 10.5, color: c.ink3),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _testButton(
                'notify',
                Icons.notifications_none_rounded,
                context.l10n.notificationLabel,
              ),
              _testButton(
                'overlay_message',
                Icons.picture_in_picture_alt_outlined,
                context.l10n.overlayLabel,
              ),
              _testButton(
                'lock_screen_confirm',
                Icons.screen_lock_portrait_outlined,
                context.l10n.lockConfirmLabel,
              ),
              _testButton(
                'takeout_overlay',
                Icons.shopping_bag_outlined,
                context.l10n.takeoutConfirmLabel,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _testButton(String kind, IconData icon, String label) {
    return OutlinedButton.icon(
      onPressed: acting ? null : () => onTest(kind),
      icon: Icon(icon, size: 16),
      label: Text(label),
    );
  }
}

class BackgroundDeliveryTestPanel extends StatelessWidget {
  const BackgroundDeliveryTestPanel({
    super.key,
    required this.c,
    required this.acting,
    required this.onTest,
  });

  final YxPalette c;
  final bool acting;
  final ValueChanged<String> onTest;

  @override
  Widget build(BuildContext context) {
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
              Icon(Icons.mark_chat_unread_outlined, color: c.ink2, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.l10n.backgroundDeliveryTitle,
                  style: serif(c, 16, weight: FontWeight.w500),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            context.l10n.backgroundDeliveryDescription,
            style: mono(c, 10.5, color: c.ink3),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _testButton(
                'notify',
                Icons.notifications_none_rounded,
                context.l10n.normalNotificationLabel,
              ),
              _testButton(
                'presence',
                Icons.picture_in_picture_alt_outlined,
                context.l10n.presenceOverlayLabel,
              ),
              _testButton(
                'lock',
                Icons.screen_lock_portrait_outlined,
                context.l10n.lockRequestLabel,
              ),
              _testButton(
                'takeout',
                Icons.shopping_bag_outlined,
                context.l10n.takeoutRequestLabel,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _testButton(String kind, IconData icon, String label) {
    return OutlinedButton.icon(
      onPressed: acting ? null : () => onTest(kind),
      icon: Icon(icon, size: 16),
      label: Text(label),
    );
  }
}

class BackgroundDeliveryTestSpec {
  const BackgroundDeliveryTestSpec({required this.content, this.behaviorJson});

  factory BackgroundDeliveryTestSpec.forKind(
    String kind,
    AppLocalizations l10n,
  ) {
    return switch (kind) {
      'presence' => BackgroundDeliveryTestSpec(
        content: l10n.backgroundTestPresenceMessage,
        behaviorJson:
            '{"kind":"overlay_message","delivery":"overlay","level":"attention_grab","behavior_id":"presence_ping"}',
      ),
      'lock' => BackgroundDeliveryTestSpec(
        content: l10n.backgroundTestLockMessage,
        behaviorJson:
            '{"kind":"lock_screen_confirm","delivery":"overlay","level":"direct_act","behavior_id":"lock_screen","requires_confirmation":true}',
      ),
      'takeout' => BackgroundDeliveryTestSpec(
        content: l10n.backgroundTestTakeoutMessage,
        behaviorJson:
            '{"kind":"takeout_overlay","delivery":"overlay","level":"direct_act","behavior_id":"takeout_order","requires_confirmation":true}',
      ),
      _ => BackgroundDeliveryTestSpec(
        content: l10n.backgroundTestDefaultMessage,
      ),
    };
  }

  final String content;
  final String? behaviorJson;
}

class PhoneControlTestPanel extends StatefulWidget {
  const PhoneControlTestPanel({
    super.key,
    required this.c,
    required this.onTest,
  });

  final YxPalette c;
  final Future<PhoneControlDebugResult> Function(String task) onTest;

  @override
  State<PhoneControlTestPanel> createState() => _PhoneControlTestPanelState();
}

class _PhoneControlTestPanelState extends State<PhoneControlTestPanel> {
  final _controller = TextEditingController();
  bool _running = false;
  bool _resultOk = true;
  String? _resultMessage;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final task = _controller.text.trim();
    if (task.isEmpty) {
      setState(() {
        _error = context.l10n.phoneControlTestEmptyTask;
        _resultMessage = null;
      });
      return;
    }
    setState(() {
      _running = true;
      _error = null;
      _resultMessage = null;
    });
    try {
      // ok=false（比如安全模式下被拒）不是异常，是后端正常返回的拒绝文案——
      // 跟真的调用 phone_control_start 工具走的是同一道 danger-mode 门禁，
      // 这里不用 try/catch 分流，直接看 result.ok 展示。
      final result = await widget.onTest(task);
      if (!mounted) return;
      setState(() {
        _resultOk = result.ok;
        _resultMessage = result.message;
      });
    } on BackendException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.surfaceEdge)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.smartphone_outlined, color: c.ink2, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.l10n.phoneControlTestTitle,
                  style: serif(c, 16, weight: FontWeight.w500),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            context.l10n.phoneControlTestDescription,
            style: mono(c, 10.5, color: c.ink3),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _controller,
            enabled: !_running,
            style: mono(c, 12, color: c.ink1),
            decoration: InputDecoration(
              isDense: true,
              hintText: context.l10n.phoneControlTestHint,
              hintStyle: mono(c, 12, color: c.ink3),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _running ? null : _run,
            icon: _running
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.play_arrow_rounded, size: 16),
            label: Text(context.l10n.phoneControlTestButton),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: mono(c, 10.5, color: c.danger)),
          ] else if (_resultMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _resultMessage!,
              style: mono(c, 10.5, color: _resultOk ? c.ink2 : c.warn),
            ),
          ],
        ],
      ),
    );
  }
}
