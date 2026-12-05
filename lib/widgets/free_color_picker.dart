import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/app_models.dart';
import 'common_widgets.dart';

/// Free HSV color picker, split out of theme_widgets.dart (which
/// remains as the aggregate export).
class FreeColorPicker extends StatefulWidget {
  const FreeColorPicker({
    super.key,
    required this.c,
    required this.color,
    required this.onChanged,
  });

  final YxPalette c;
  final Color color;
  final ValueChanged<Color> onChanged;

  @override
  State<FreeColorPicker> createState() => _FreeColorPickerState();
}

class _FreeColorPickerState extends State<FreeColorPicker> {
  late HSVColor _hsv = HSVColor.fromColor(widget.color);
  late double _alpha = widget.color.a;
  late final List<TextEditingController> _rgb = [
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];
  late final TextEditingController _hex = TextEditingController();

  @override
  void initState() {
    super.initState();
    _syncFields(widget.color);
  }

  @override
  void dispose() {
    for (final controller in _rgb) {
      controller.dispose();
    }
    _hex.dispose();
    super.dispose();
  }

  Color get _color => _hsv.toColor().withValues(alpha: _alpha);

  void _emit() {
    final color = _color;
    _syncFields(color);
    widget.onChanged(color);
  }

  void _syncFields(Color color) {
    final values = [
      color.r,
      color.g,
      color.b,
    ].map((value) => (value * 255).round().toString()).toList();
    for (var i = 0; i < 3; i++) {
      _rgb[i].text = values[i];
    }
    _hex.text =
        '#${color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';
  }

  void _setSv(Offset position, Size size) {
    setState(() {
      _hsv = _hsv
          .withSaturation((position.dx / size.width).clamp(0, 1))
          .withValue((1 - position.dy / size.height).clamp(0, 1));
    });
    _emit();
  }

  void _applyRgb() {
    final values = _rgb.map((item) => int.tryParse(item.text)).toList();
    if (values.any((value) => value == null || value < 0 || value > 255)) {
      return;
    }
    final color = Color.fromARGB(
      (_alpha * 255).round(),
      values[0]!,
      values[1]!,
      values[2]!,
    );
    setState(() => _hsv = HSVColor.fromColor(color));
    _emit();
  }

  void _applyHex(String raw) {
    final value = raw.trim().replaceFirst('#', '');
    if (!RegExp(r'^[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$').hasMatch(value)) {
      return;
    }
    final argb = value.length == 6
        ? int.parse('FF$value', radix: 16)
        : int.parse(value, radix: 16);
    final color = Color(argb);
    setState(() {
      _hsv = HSVColor.fromColor(color);
      _alpha = color.a;
    });
    _emit();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.themeFreeColor, style: mono(c, 11, color: c.ink3)),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            const height = 180.0;
            return GestureDetector(
              onPanDown: (details) =>
                  _setSv(details.localPosition, Size(width, height)),
              onPanUpdate: (details) =>
                  _setSv(details.localPosition, Size(width, height)),
              child: CustomPaint(
                painter: _SvPainter(hue: _hsv.hue),
                foregroundPainter: _PickerMarkerPainter(
                  position: Offset(
                    _hsv.saturation * width,
                    (1 - _hsv.value) * height,
                  ),
                ),
                child: const SizedBox(height: height, width: double.infinity),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        Text(
          context.l10n.themeHue(_hsv.hue.round()),
          style: mono(c, 10, color: c.ink3),
        ),
        Slider(
          value: _hsv.hue,
          min: 0,
          max: 360,
          onChanged: (value) {
            setState(() => _hsv = _hsv.withHue(value));
            _emit();
          },
        ),
        Text(
          context.l10n.themeOpacity((_alpha * 100).round()),
          style: mono(c, 10, color: c.ink3),
        ),
        Slider(
          value: _alpha,
          onChanged: (value) {
            setState(() => _alpha = value);
            _emit();
          },
        ),
        Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              Expanded(
                child: TextField(
                  controller: _rgb[i],
                  keyboardType: TextInputType.number,
                  onSubmitted: (_) => _applyRgb(),
                  decoration: InputDecoration(labelText: ['R', 'G', 'B'][i]),
                ),
              ),
              if (i < 2) const SizedBox(width: 7),
            ],
            const SizedBox(width: 7),
            IconButton(
              onPressed: _applyRgb,
              tooltip: context.l10n.themeApplyRgbTooltip,
              icon: const Icon(Icons.check_rounded),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _hex,
          onSubmitted: _applyHex,
          decoration: const InputDecoration(
            labelText: 'HEX（#AARRGGBB）',
            suffixIcon: Icon(Icons.keyboard_return_rounded),
          ),
        ),
      ],
    );
  }
}

class _SvPainter extends CustomPainter {
  const _SvPainter({required this.hue});
  final double hue;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: [Colors.white, HSVColor.fromAHSV(1, hue, 1, 1).toColor()],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_SvPainter oldDelegate) => oldDelegate.hue != hue;
}

class _PickerMarkerPainter extends CustomPainter {
  const _PickerMarkerPainter({required this.position});
  final Offset position;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(position, 7, Paint()..color = Colors.white);
    canvas.drawCircle(
      position,
      6,
      Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_PickerMarkerPainter oldDelegate) =>
      oldDelegate.position != position;
}

