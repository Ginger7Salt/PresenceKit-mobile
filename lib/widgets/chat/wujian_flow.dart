import 'dart:math' as math;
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
        if (time != null && time!.isNotEmpty)
          Text(' · $time', style: referenceUiText(c, 12, color: c.ink3)),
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

/// Decorative marks for file bars. A file message picks one glyph from
/// this pool, so the flow feels hand-touched rather than stamped out,
/// while each individual message always wears the same mark.
enum WujianFileMarkGlyph {
  /// Four small diamonds in a square cluster (the prototype's own mark).
  quadDiamonds,

  /// Four-point sparkle star.
  star4,

  /// Single outlined diamond.
  diamond,

  /// Ring of small dots, echoing the Chat tab glyph.
  dotRing,

  /// Outlined triangle.
  triangle,

  /// Crescent moon.
  crescent,
}

/// Stable pool index for [seed]: FNV-1a (32-bit) over the seed's code
/// units, taken modulo the pool size. Pure and platform-independent —
/// the same seed yields the same glyph on every build and rebuild,
/// unlike identity-based hashing.
int wujianFileMarkIndex(String seed) {
  var hash = 0x811c9dc5;
  for (final unit in seed.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash % WujianFileMarkGlyph.values.length;
}

WujianFileMarkGlyph wujianFileMarkGlyphFor(String seed) =>
    WujianFileMarkGlyph.values[wujianFileMarkIndex(seed)];

/// The small mark at the left edge of a file bar, drawn in the theme
/// colour at a quiet alpha. [seed] decides the glyph (see
/// [wujianFileMarkIndex]); the same message always renders the same one.
class WujianFileMark extends StatelessWidget {
  const WujianFileMark({
    super.key,
    required this.c,
    required this.seed,
    this.size = 16,
  });

  final YxPalette c;
  final String seed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _WujianFileMarkPainter(
        glyph: wujianFileMarkGlyphFor(seed),
        color: c.character.withValues(alpha: .8),
      ),
    );
  }
}

class _WujianFileMarkPainter extends CustomPainter {
  const _WujianFileMarkPainter({required this.glyph, required this.color});

  final WujianFileMarkGlyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Draw in a 16-unit box, scaled to the requested size.
    canvas.scale(size.width / 16, size.height / 16);
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeJoin = StrokeJoin.round;
    switch (glyph) {
      case WujianFileMarkGlyph.quadDiamonds:
        for (final center in const [
          Offset(4.2, 4.2),
          Offset(11.8, 4.2),
          Offset(4.2, 11.8),
          Offset(11.8, 11.8),
        ]) {
          canvas.drawPath(_diamondPath(center, 2.1), fill);
        }
      case WujianFileMarkGlyph.star4:
        canvas.drawPath(
          Path()
            ..moveTo(8, 1)
            ..quadraticBezierTo(9.6, 6.4, 15, 8)
            ..quadraticBezierTo(9.6, 9.6, 8, 15)
            ..quadraticBezierTo(6.4, 9.6, 1, 8)
            ..quadraticBezierTo(6.4, 6.4, 8, 1)
            ..close(),
          fill,
        );
      case WujianFileMarkGlyph.diamond:
        canvas.drawPath(_diamondPath(const Offset(8, 8), 6.4), stroke);
      case WujianFileMarkGlyph.dotRing:
        for (var i = 0; i < 8; i++) {
          final angle = i * math.pi / 4;
          canvas.drawCircle(
            Offset(8 + 5.4 * math.cos(angle), 8 + 5.4 * math.sin(angle)),
            1.15,
            fill,
          );
        }
      case WujianFileMarkGlyph.triangle:
        canvas.drawPath(
          Path()
            ..moveTo(8, 2.2)
            ..lineTo(14.2, 13)
            ..lineTo(1.8, 13)
            ..close(),
          stroke,
        );
      case WujianFileMarkGlyph.crescent:
        final outer = Path()
          ..addOval(Rect.fromCircle(center: const Offset(8, 8), radius: 6.4));
        final cut = Path()
          ..addOval(Rect.fromCircle(center: const Offset(11, 6), radius: 5.2));
        canvas.drawPath(
          Path.combine(PathOperation.difference, outer, cut),
          fill,
        );
    }
  }

  Path _diamondPath(Offset center, double half) => Path()
    ..moveTo(center.dx, center.dy - half)
    ..lineTo(center.dx + half, center.dy)
    ..lineTo(center.dx, center.dy + half)
    ..lineTo(center.dx - half, center.dy)
    ..close();

  @override
  bool shouldRepaint(_WujianFileMarkPainter oldDelegate) =>
      oldDelegate.glyph != glyph || oldDelegate.color != color;
}

/// Rounded container bar for a file message, modelled on the prototype's
/// "synced to space" strip: full width of the message column, the shared
/// fold-card chrome, a small pooled mark at the left and the file's own
/// content beside it. When [inkKey] or [onTap] is given the bar is one
/// tappable surface (a null [onTap] renders it disabled, e.g. mid-load).
class WujianFileBar extends StatelessWidget {
  const WujianFileBar({
    super.key,
    required this.c,
    required this.seed,
    required this.child,
    this.onTap,
    this.inkKey,
  });

  final YxPalette c;

  /// Seed for the mark pool: his files use the artifact id, mine use the
  /// filename — either way the mark is stable per message.
  final String seed;
  final Widget child;
  final VoidCallback? onTap;
  final Key? inkKey;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: WujianFileMark(c: c, seed: seed),
          ),
          const SizedBox(width: 10),
          Expanded(child: child),
        ],
      ),
    );
    return Container(
      width: double.infinity,
      decoration: wujianFoldDecoration(c),
      child: inkKey == null && onTap == null
          ? content
          : Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: inkKey,
                onTap: onTap,
                borderRadius: BorderRadius.circular(10),
                child: content,
              ),
            ),
    );
  }
}
