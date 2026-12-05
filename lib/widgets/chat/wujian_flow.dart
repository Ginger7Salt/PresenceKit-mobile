import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../models/app_models.dart';
import '../../models/tool_activity.dart';
import '../common_widgets.dart';
import '../reference_typography.dart';

/// Card surface for the Wujian chat flow: the prototype draws cards in
/// #fffdfa on the paper background (dark theme: the deeper panel tone).
Color wujianCardColor(YxPalette c) =>
    c.surface.computeLuminance() < .2 ? c.surfaceDeep : c.surface;

/// Shared chrome for the prototype's fold cards (reasoning / activity):
/// card face, 1px line border, radius 10.
BoxDecoration wujianFoldDecoration(YxPalette c) => BoxDecoration(
  color: wujianCardColor(c),
  border: Border.all(color: c.surfaceEdge),
  borderRadius: BorderRadius.circular(10),
);

/// Prototype `.date-stamp`: a quiet centred line at the head of the flow.
class WujianDateStamp extends StatelessWidget {
  const WujianDateStamp({super.key, required this.c});
  final YxPalette c;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 22),
      child: Center(
        child: Text(
          MaterialLocalizations.of(context).formatFullDate(DateTime.now()),
          style: referenceUiText(c, 11, color: c.ink3, spacing: 2.4),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

/// Prototype `.by` line. His messages carry the 24px round avatar; the
/// user's own line is just the plum name plus time, no avatar.
class WujianByLine extends StatelessWidget {
  const WujianByLine({
    super.key,
    required this.c,
    required this.name,
    this.time,
    this.avatarBytes,
    this.user = false,
  });
  final YxPalette c;
  final String name;
  final String? time;
  final Uint8List? avatarBytes;
  final bool user;

  @override
  Widget build(BuildContext context) {
    final nameStyle = referenceUiText(
      c,
      12,
      color: user ? c.character : c.ink2,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!user) ...[
          YxAvatar(
            c: c,
            text: name.isEmpty ? ' ' : name.characters.first,
            imageBytes: avatarBytes,
            size: 24,
            cornerRadius: 12,
          ),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            name,
            style: nameStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (time != null)
          Text(' · $time', style: referenceUiText(c, 12, color: c.ink3)),
      ],
    );
  }
}

/// Prototype `.msg-actions`: the small visible action row under his
/// messages (copy / quote reply / delete round).
class WujianMessageActions extends StatelessWidget {
  const WujianMessageActions({
    super.key,
    required this.c,
    this.onCopy,
    this.onReply,
    this.onDeleteRound,
  });
  final YxPalette c;
  final VoidCallback? onCopy;
  final VoidCallback? onReply;
  final VoidCallback? onDeleteRound;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget action(String label, VoidCallback onTap) => InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
        child: Text(label, style: referenceUiText(c, 11, color: c.ink3)),
      ),
    );
    return Row(
      children: [
        if (onCopy != null) action(l10n.copyAction, onCopy!),
        if (onReply != null) ...[
          const SizedBox(width: 14),
          action(l10n.chatQuoteReplyAction, onReply!),
        ],
        if (onDeleteRound != null) ...[
          const SizedBox(width: 14),
          action(l10n.chatDeleteRound, onDeleteRound!),
        ],
      ],
    );
  }
}

/// Plain, honest empty state for the rebuilt flow: one quiet line, the
/// composer below does the rest. No greeting page.
class WujianChatEmptyState extends StatelessWidget {
  const WujianChatEmptyState({super.key, required this.c});
  final YxPalette c;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Text(
          context.l10n.chatFlowEmptyHint,
          style: referenceUiText(c, 13, color: c.ink3),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

/// Prototype activity fold: one card per tool activity, spinner while
/// running, activity name on the left and its status word on the right.
class WujianActivityFold extends StatelessWidget {
  const WujianActivityFold({
    super.key,
    required this.c,
    required this.activity,
  });
  final YxPalette c;
  final ToolActivity activity;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = switch (activity.status) {
      'success' => l10n.toolActivitySuccess,
      'error' => l10n.toolActivityError,
      'pending_confirmation' => l10n.toolActivityPending,
      'running' => l10n.toolActivityRunning,
      _ => l10n.toolActivityUnknown,
    };
    final Widget leading = switch (activity.status) {
      'running' => SizedBox(
        width: 13,
        height: 13,
        child: CircularProgressIndicator(strokeWidth: 1.6, color: c.character),
      ),
      'success' => Icon(Icons.check_circle_outline, size: 15, color: c.ok),
      'error' => Icon(Icons.error_outline, size: 15, color: c.danger),
      _ => Icon(Icons.schedule, size: 15, color: c.ink3),
    };
    return Semantics(
      label: '${activity.name}: $label',
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: wujianFoldDecoration(c),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                activity.name,
                style: referenceUiText(c, 12, color: c.ink2),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(label, style: referenceUiText(c, 11, color: c.ink3)),
          ],
        ),
      ),
    );
  }
}
