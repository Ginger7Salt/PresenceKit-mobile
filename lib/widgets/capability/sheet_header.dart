import 'package:flutter/material.dart';
import '../../models/app_models.dart';
import '../../l10n/l10n.dart';
import '../common_widgets.dart';

class CapabilitySheetHeader extends StatelessWidget {
  const CapabilitySheetHeader({
    super.key,
    required this.c,
    required this.controlsOnly,
    required this.acting,
    required this.onRefresh,
  });
  final YxPalette c;
  final bool controlsOnly, acting;
  final VoidCallback onRefresh;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
    child: Row(
      children: [
        Icon(Icons.health_and_safety_outlined, color: c.ink2),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            controlsOnly
                ? context.l10n.settingsPermissionsTitle
                : context.l10n.capabilityTitle,
            style: serif(c, 22, weight: FontWeight.w500),
          ),
        ),
        YxIconButton(
          c: c,
          icon: Icons.refresh_rounded,
          onPressed: acting ? () {} : onRefresh,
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
  );
}
