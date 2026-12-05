import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/app_models.dart';
import '../models/theme_models.dart';
import 'common_widgets.dart';
import 'free_color_picker.dart';
import 'theme_sheet_parts.dart';

/// Per-preset color editor sheet, split out of theme_widgets.dart
/// (which remains as the aggregate export).
class ThemeColorEditorSheet extends StatefulWidget {
  const ThemeColorEditorSheet({
    super.key,
    required this.c,
    required this.preset,
    required this.onSave,
  });

  final YxPalette c;
  final ThemeColorPreset preset;
  final Future<void> Function(ThemeColorPreset preset) onSave;

  @override
  State<ThemeColorEditorSheet> createState() => _ThemeColorEditorSheetState();
}

class _ThemeColorEditorSheetState extends State<ThemeColorEditorSheet> {
  late YxPalette _draft = widget.preset.palette;
  late final TextEditingController _name = TextEditingController(
    text: widget.preset.name,
  );
  String _selected = 'character';
  bool _saving = false;

  static const roles = <(String, IconData)>[
    ('surface', Icons.layers_outlined),
    ('surfaceSoft', Icons.notes_outlined),
    ('surfaceDeep', Icons.inbox_outlined),
    ('surfaceEdge', Icons.border_outer_rounded),
    ('ink1', Icons.title_rounded),
    ('ink2', Icons.text_fields_rounded),
    ('ink3', Icons.short_text_rounded),
    ('ink4', Icons.linear_scale_rounded),
    ('character', Icons.spa_outlined),
    ('characterDeep', Icons.view_sidebar_outlined),
    ('characterSoft', Icons.select_all_rounded),
    ('characterOn', Icons.text_format_rounded),
    ('danger', Icons.warning_amber_rounded),
    ('warn', Icons.notifications_none_rounded),
    ('ok', Icons.check_circle_outline_rounded),
    ('send', Icons.send_rounded),
    ('userBubble', Icons.chat_bubble_outline_rounded),
    ('userBubbleText', Icons.format_color_text),
    ('scrim', Icons.gradient_rounded),
  ];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Color get selectedColor => switch (_selected) {
    'surface' => _draft.surface,
    'surfaceSoft' => _draft.surfaceSoft,
    'surfaceDeep' => _draft.surfaceDeep,
    'surfaceEdge' => _draft.surfaceEdge,
    'ink1' => _draft.ink1,
    'ink2' => _draft.ink2,
    'ink3' => _draft.ink3,
    'ink4' => _draft.ink4,
    'character' => _draft.character,
    'characterDeep' => _draft.characterDeep,
    'characterSoft' => _draft.characterSoft,
    'characterOn' => _draft.characterOn,
    'danger' => _draft.danger,
    'warn' => _draft.warn,
    'ok' => _draft.ok,
    'send' => _draft.send,
    'userBubble' => _draft.userBubble,
    'userBubbleText' => _draft.userBubbleText,
    'scrim' => _draft.scrim,
    _ => _draft.character,
  };

  void _setColor(Color value) {
    setState(() {
      _draft = switch (_selected) {
        'surface' => _draft.copyWith(surface: value),
        'surfaceSoft' => _draft.copyWith(surfaceSoft: value),
        'surfaceDeep' => _draft.copyWith(surfaceDeep: value),
        'surfaceEdge' => _draft.copyWith(surfaceEdge: value),
        'ink1' => _draft.copyWith(ink1: value),
        'ink2' => _draft.copyWith(ink2: value),
        'ink3' => _draft.copyWith(ink3: value),
        'ink4' => _draft.copyWith(ink4: value),
        'character' => _draft.copyWith(character: value),
        'characterDeep' => _draft.copyWith(characterDeep: value),
        'characterSoft' => _draft.copyWith(characterSoft: value),
        'characterOn' => _draft.copyWith(characterOn: value),
        'danger' => _draft.copyWith(danger: value),
        'warn' => _draft.copyWith(warn: value),
        'ok' => _draft.copyWith(ok: value),
        'send' => _draft.copyWith(send: value),
        'userBubble' => _draft.copyWith(userBubble: value),
        'userBubbleText' => _draft.copyWith(userBubbleText: value),
        'scrim' => _draft.copyWith(scrim: value),
        _ => _draft,
      };
    });
  }

  Future<void> _pickPreviewColor(String role) async {
    setState(() => _selected = role);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
          child: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(themeRoleLabel(context.l10n, role)),
              const SizedBox(height: 12),
              FreeColorPicker(c: _draft, color: selectedColor, onChanged: _setColor),
              TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l10n.cancelAction)),
            ],
          )),
        ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await widget.onSave(
      widget.preset.copyWith(name: _name.text, palette: _draft),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.96,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.surfaceEdge)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ThemeSheetHeader(c: c, title: context.l10n.themeEditTitle),
              TextField(
                controller: _name,
                decoration: InputDecoration(
                  labelText: context.l10n.themePresetNameLabel,
                ),
              ),
              const SizedBox(height: 12),
              _ThemePreview(c: _draft, onSelect: _pickPreviewColor),
              const SizedBox(height: 14),
              Text(
                context.l10n.themeComponentColors,
                style: mono(c, 11, color: c.ink3),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [for (final role in roles) _roleChip(c, role)],
              ),
              const SizedBox(height: 16),
              FreeColorPicker(
                key: ValueKey(_selected),
                c: c,
                color: selectedColor,
                onChanged: _setColor,
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: Text(context.l10n.cancelAction),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(shape: const RoundedRectangleBorder()),
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_rounded, size: 18),
                    label: Text(context.l10n.saveAction),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roleChip(YxPalette c, (String, IconData) role) {
    final selected = role.$1 == _selected;
    return ChoiceChip(
      avatar: Icon(role.$2, size: 15),
      label: Text(themeRoleLabel(context.l10n, role.$1)),
      selected: selected,
      onSelected: (_) => setState(() => _selected = role.$1),
    );
  }
}


class _ThemePreview extends StatelessWidget {
  const _ThemePreview({required this.c, required this.onSelect});
  final YxPalette c;
  final ValueChanged<String> onSelect;

  Widget area(BuildContext context, String role, Color color, Widget child,
      {EdgeInsets padding = const EdgeInsets.all(12)}) => Semantics(
    button: true,
    label: themeRoleLabel(context.l10n, role),
    child: Tooltip(
      message: themeRoleLabel(context.l10n, role),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelect(role),
        child: Container(color: color, padding: padding, child: child),
      ),
    ),
  );

  Widget sample(BuildContext context, String role, Color color) => area(
    context, role, Colors.transparent,
    Text('Aa', style: TextStyle(color: color, fontSize: 18)),
    padding: const EdgeInsets.all(6),
  );

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: area(context, 'surfaceEdge', c.surfaceEdge,
      area(context, 'surface', c.surface, Column(children: [
        area(context, 'characterDeep', c.characterDeep, Row(children: [
          area(context, 'character', c.character, const Icon(Icons.person_outline)),
          sample(context, 'characterOn', c.characterOn),
          const Spacer(),
          Icon(Icons.menu, color: c.characterOn),
        ])),
        const SizedBox(height: 8),
        Align(alignment: Alignment.centerLeft, child:
          area(context, 'characterSoft', c.characterSoft, sample(context, 'ink1', c.ink1))),
        const SizedBox(height: 8),
        Align(alignment: Alignment.centerRight, child:
          area(context, 'userBubble', c.userBubble, sample(context, 'userBubbleText', c.userBubbleText))),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          sample(context, 'ink2', c.ink2), sample(context, 'ink3', c.ink3), sample(context, 'ink4', c.ink4),
        ]),
        area(context, 'surfaceSoft', c.surfaceSoft, Row(children: [
          Expanded(child: area(context, 'surfaceDeep', c.surfaceDeep, sample(context, 'ink2', c.ink2))),
          area(context, 'send', c.send, Icon(Icons.arrow_upward, color: c.characterOn)),
        ])),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          for (final entry in {'ok': c.ok, 'warn': c.warn, 'danger': c.danger, 'scrim': c.scrim}.entries)
            sample(context, entry.key, entry.value),
        ]),
      ])), padding: const EdgeInsets.all(2)),
  );
}

