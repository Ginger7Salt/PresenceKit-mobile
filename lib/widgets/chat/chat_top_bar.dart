// Chat widget split from chat_widgets.dart (Phase 3). Class bodies are
// verbatim; _QuoteBar/_ChatDateDivider were renamed QuoteBar/ChatDateDivider
// because Dart privates cannot cross libraries.

import '../letter_flow_text.dart';
import '../reference_typography.dart';
import '../reverie_scene.dart';
import '../../models/ui_layout.dart';
import '../conversation_presentation.dart';
import 'dart:math' as math;
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../../models/dream_appearance.dart';
import '../dream_flow_chrome.dart';
import 'package:flutter/services.dart';
import '../../controllers/chat_controller.dart';
import '../../controllers/voice_input_controller.dart';
import '../../l10n/l10n.dart';
import '../../models/app_models.dart';
import '../../services/character_naming.dart';
import '../../widgets/common_widgets.dart';
import '../chat_image.dart';
import '../inline_display_text.dart';
import '../assistant_markdown.dart';
import '../../models/markdown_display.dart';
import '../../models/inline_display.dart';
import '../../models/screen_context.dart';


class JumpToLatestButton extends StatelessWidget {
  const JumpToLatestButton({
    super.key,
    required this.c,
    required this.onPressed,
    this.unreadCount = 0,
  });

  final YxPalette c;
  final VoidCallback onPressed;
  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: c.characterDeep,
              shape: BoxShape.circle,
              border: Border.all(color: c.characterOn.withValues(alpha: 0.38)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: Center(
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: c.characterOn,
                      size: 20,
                    ),
                  ),
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: -10,
                    top: -7,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: c.warn,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$unreadCount',
                        style: mono(
                          c,
                          9,
                          color: c.characterOn,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ChatTopBar extends StatelessWidget {
  const ChatTopBar({
    super.key,
    required this.c,
    required this.dark,
    required this.presence,
    required this.prefs,
    required this.profileDisplayName,
    required this.profileAvatarBytes,
    required this.onToggleTheme,
    required this.onOpenDrawer,
    required this.onOpenSettings,
    this.connected = false,
    this.onDetails,
  });

  final YxPalette c;
  final bool dark;
  final PresenceSnapshot presence;
  final YxPrefs prefs;
  final String profileDisplayName;
  final Uint8List? profileAvatarBytes;
  final VoidCallback onToggleTheme;
  final VoidCallback onOpenDrawer;
  final VoidCallback onOpenSettings;
  final bool connected;
  final VoidCallback? onDetails;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: c.characterDeep,
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
      child: Column(
        children: [
          Row(
            children: [
              YxIconButton(
                c: c,
                icon: Icons.menu_rounded,
                onPressed: onOpenDrawer,
                onDark: true,
                tooltip: context.l10n.drawerTooltip,
              ),
              const SizedBox(width: 8),
              ChatConnectionAvatar(
                c: c,
                onDark: true,
                size: 32,
                imageBytes: profileAvatarBytes,
                name: profileDisplayName,
                connected: connected,
                onDetails: onDetails ?? onOpenSettings,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  profileDisplayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: serif(
                    c,
                    18,
                    color: c.characterOn,
                    weight: FontWeight.w500,
                  ),
                ),
              ),
              YxIconButton(
                c: c,
                icon: Icons.tune_rounded,
                onPressed: onOpenSettings,
                onDark: true,
                tooltip: context.l10n.preferencesTooltip,
              ),
              const SizedBox(width: 6),
              YxIconButton(
                c: c,
                icon: dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                onPressed: onToggleTheme,
                onDark: true,
                tooltip: dark
                    ? context.l10n.switchToLightTooltip
                    : context.l10n.switchToDarkTooltip,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class FloatingDrawerButton extends StatelessWidget {
  const FloatingDrawerButton({
    super.key,
    required this.c,
    required this.onOpenDrawer,
  });

  final YxPalette c;
  final VoidCallback onOpenDrawer;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surfaceSoft.withValues(alpha: 0.94),
        border: Border.all(color: c.surfaceEdge),
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: c.scrim.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: YxIconButton(
        c: c,
        icon: Icons.menu_rounded,
        onPressed: onOpenDrawer,
        tooltip: context.l10n.drawerTooltip,
      ),
    );
  }
}
