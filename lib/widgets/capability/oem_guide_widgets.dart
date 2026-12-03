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

class OemBackgroundGuide extends StatelessWidget {
  const OemBackgroundGuide({required this.c, required this.appDisplayName});

  final YxPalette c;
  final String appDisplayName;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(48, 0, 16, 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.surfaceEdge)),
      ),
      child: Text(
        context.l10n.oemBackgroundGuide(appDisplayName),
        style: mono(c, 10.5, color: c.ink3),
      ),
    );
  }
}

class CapabilityRow extends StatelessWidget {
  const CapabilityRow({
    super.key,
    required this.c,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.actionLabel,
    this.onPressed,
    this.trailing,
  });

  final YxPalette c;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final String actionLabel;
  final VoidCallback? onPressed;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final controls =
        trailing ??
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            YxStatusPill(c: c, enabled: enabled),
            if (onPressed != null) ...[
              const SizedBox(width: 8),
              OutlinedButton(onPressed: onPressed, child: Text(actionLabel)),
            ],
          ],
        );
    return LayoutBuilder(
      builder: (context, constraints) {
        final label = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: c.ink2, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: serif(c, 16, weight: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: mono(c, 10.5, color: c.ink3)),
                ],
              ),
            ),
          ],
        );
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.surfaceEdge)),
          ),
          child:
              (constraints.maxWidth < 360 ||
                      MediaQuery.textScalerOf(context).scale(16) > 24) &&
                  (onPressed != null ||
                      trailing != null && trailing is! SizedBox)
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    label,
                    const SizedBox(height: 10),
                    Align(alignment: Alignment.centerRight, child: controls),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: label),
                    const SizedBox(width: 12),
                    controls,
                  ],
                ),
        );
      },
    );
  }
}

class YxStatusPill extends StatelessWidget {
  const YxStatusPill({
    super.key,
    required this.c,
    required this.enabled,
    this.waiting = false,
    this.enabledLabel,
    this.disabledLabel,
    this.waitingLabel,
  });

  final YxPalette c;
  final bool enabled;
  final bool waiting;
  final String? enabledLabel;
  final String? disabledLabel;
  final String? waitingLabel;

  @override
  Widget build(BuildContext context) {
    final text = waiting
        ? waitingLabel ?? context.l10n.checkingStatus
        : enabled
        ? enabledLabel ?? context.l10n.enabledStatus
        : disabledLabel ?? context.l10n.disabledStatus;
    final color = waiting
        ? c.warn
        : enabled
        ? c.ok
        : c.danger;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(1),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: mono(c, 10, color: color, weight: FontWeight.w700),
      ),
    );
  }
}
