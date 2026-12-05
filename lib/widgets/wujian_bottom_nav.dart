import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/app_models.dart';
import 'common_widgets.dart';

/// Wujian 3-tab bottom bar (Phase 2): Chat | Spaces | Life.
/// Dream is a fullscreen route and never shows this bar.
class WujianBottomNav extends StatelessWidget {
  const WujianBottomNav({
    super.key,
    required this.c,
    required this.route,
    required this.onRoute,
  });

  final YxPalette c;
  final AppRoute route;
  final ValueChanged<AppRoute> onRoute;

  static bool showsFor(AppRoute route) => route != AppRoute.dream;

  AppRoute get _selected {
    switch (route) {
      case AppRoute.studio:
        return AppRoute.studio;
      case AppRoute.lifeHub:
      case AppRoute.lifeRecords:
      case AppRoute.conversationCalendar:
      case AppRoute.diary:
      case AppRoute.garden:
        return AppRoute.lifeHub;
      default:
        return AppRoute.chat;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final selected = _selected;
    final tabs = <(AppRoute, IconData, String)>[
      (AppRoute.chat, Icons.chat_bubble_outline_rounded, l10n.wujianChatTab),
      (AppRoute.studio, Icons.auto_awesome_mosaic_outlined, l10n.wujianStudioTab),
      (AppRoute.lifeHub, Icons.home_outlined, l10n.wujianLifeTab),
    ];
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.surfaceEdge)),
      ),
      child: Row(
        children: [
          for (final tab in tabs)
            Expanded(
              child: InkWell(
                onTap: () => onRoute(tab.$1),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      tab.$2,
                      size: 20,
                      color: selected == tab.$1 ? c.character : c.ink3,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tab.$3,
                      style: mono(
                        c,
                        10,
                        color: selected == tab.$1 ? c.character : c.ink3,
                        weight: selected == tab.$1
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
