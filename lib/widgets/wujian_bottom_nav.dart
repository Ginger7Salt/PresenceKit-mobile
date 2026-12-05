import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/app_models.dart';
import 'reference_typography.dart';

/// Wujian 3-tab bottom bar (Phase 2): Chat | Spaces | Life.
/// Dream is a fullscreen route and never shows this bar.
///
/// The tab glyphs are hand-drawn to match the prototype: a dotted ring
/// for Chat, four small diamonds for Spaces and a thin outline house
/// for Life — not Material stock icons.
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
    final tabs = <(AppRoute, String)>[
      (AppRoute.chat, l10n.wujianChatTab),
      (AppRoute.studio, l10n.wujianStudioTab),
      (AppRoute.lifeHub, l10n.wujianLifeTab),
    ];
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(
          top: BorderSide(color: c.surfaceEdge, width: 0.5),
        ),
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
                    _WujianTabIcon(
                      route: tab.$1,
                      color: selected == tab.$1
                          ? c.character
                          : c.character.withValues(alpha: 0.72),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tab.$2,
                      style: referenceUiText(
                        c,
                        11,
                        color: selected == tab.$1 ? c.ink1 : c.ink3,
                      ).copyWith(
                        fontWeight: selected == tab.$1
                            ? FontWeight.w700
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

/// One prototype tab glyph, drawn at 22px in a 24px box.
class _WujianTabIcon extends StatelessWidget {
  const _WujianTabIcon({required this.route, required this.color});

  final AppRoute route;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final painter = switch (route) {
      AppRoute.studio => _FourDiamondsPainter(color),
      AppRoute.lifeHub => _HouseOutlinePainter(color),
      _ => _DottedRingPainter(color),
    };
    return SizedBox(
      width: 24,
      height: 24,
      child: CustomPaint(painter: painter),
    );
  }
}

/// Chat: a ring of twelve small dots.
class _DottedRingPainter extends CustomPainter {
  const _DottedRingPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final center = Offset(size.width / 2, size.height / 2);
    const ringRadius = 7.5;
    const dotRadius = 1.35;
    for (var i = 0; i < 12; i++) {
      final angle = i * math.pi * 2 / 12;
      canvas.drawCircle(
        center +
            Offset(ringRadius * math.cos(angle), ringRadius * math.sin(angle)),
        dotRadius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DottedRingPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Spaces: four small diamonds in a 2x2 cluster.
class _FourDiamondsPainter extends CustomPainter {
  const _FourDiamondsPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final cx = size.width / 2;
    final cy = size.height / 2;
    const offset = 4.6;
    const half = 3.9;
    for (final dx in [-offset, offset]) {
      for (final dy in [-offset, offset]) {
        final path = Path()
          ..moveTo(cx + dx, cy + dy - half)
          ..lineTo(cx + dx + half, cy + dy)
          ..lineTo(cx + dx, cy + dy + half)
          ..lineTo(cx + dx - half, cy + dy)
          ..close();
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_FourDiamondsPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Life: a thin outline house (roof + walls), no fill.
class _HouseOutlinePainter extends CustomPainter {
  const _HouseOutlinePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final s = size.width / 24;
    final path = Path()
      ..moveTo(3.5 * s, 11.2 * s)
      ..lineTo(12 * s, 4 * s)
      ..lineTo(20.5 * s, 11.2 * s)
      ..moveTo(5.8 * s, 9.6 * s)
      ..lineTo(5.8 * s, 19.5 * s)
      ..lineTo(18.2 * s, 19.5 * s)
      ..lineTo(18.2 * s, 9.6 * s);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_HouseOutlinePainter oldDelegate) =>
      oldDelegate.color != color;
}
