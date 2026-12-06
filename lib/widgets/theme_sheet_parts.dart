import 'package:flutter/material.dart';

import '../models/app_models.dart';
import 'common_widgets.dart';

/// Shared building blocks for the theme sheets (header row and
/// preset color dot), split out of theme_widgets.dart.
class ThemeSheetHeader extends StatelessWidget {
  const ThemeSheetHeader({super.key, required this.c, required this.title});
  final YxPalette c;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 12),
      child: Row(
        children: [
          Icon(Icons.palette_outlined, color: c.ink2),
          const SizedBox(width: 10),
          Expanded(child: Text(title, style: serif(c, 22))),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }
}


class ThemeColorDot extends StatelessWidget {
  const ThemeColorDot({super.key, required this.color, required this.border});
  final Color color;
  final Color border;
  final double size = 18;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      margin: const EdgeInsets.only(left: 3),
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: border),
      ),
    );
  }
}
