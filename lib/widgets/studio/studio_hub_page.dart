import 'package:flutter/material.dart';

import '../../controllers/studio_controller.dart';
import '../../l10n/l10n.dart';
import '../../models/app_models.dart';
import '../../models/studio_models.dart';
import '../common_widgets.dart';
import 'studio_space_detail_page.dart';

/// Muse studio hub (Phase 4.1): segmented Spaces/Library switch, search,
/// and a 2-column space grid — no horizontal capsule strip.
/// Data comes only from [StudioController]; unavailable backend endpoints
/// render the honest empty state.
class StudioHubPage extends StatefulWidget {
  const StudioHubPage({
    super.key,
    required this.c,
    required this.controller,
    required this.onCreateSpace,
  });

  final YxPalette c;
  final StudioController controller;
  final Future<void> Function(String title) onCreateSpace;

  @override
  State<StudioHubPage> createState() => _StudioHubPageState();
}

class _StudioHubPageState extends State<StudioHubPage> {
  bool _showLibrary = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.controller.load();
    });
  }

  Future<void> _promptCreate() async {
    final l10n = context.l10n;
    final input = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.studioNewSpace),
        content: TextField(controller: input, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancelAction),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, input.text.trim()),
            child: Text(l10n.saveAction),
          ),
        ],
      ),
    );
    if (title != null && title.isNotEmpty) {
      await widget.onCreateSpace(title);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = widget.c;
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        return Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
              decoration: BoxDecoration(
                color: c.surface,
                border: Border(bottom: BorderSide(color: c.surfaceEdge)),
              ),
              child: Row(
                children: [
                  Text(
                    l10n.studioTitle,
                    style: serif(c, 17, color: c.ink1, weight: FontWeight.w600),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _promptCreate,
                    icon: Icon(Icons.add, size: 16, color: c.character),
                    label: Text(
                      l10n.studioNewSpace,
                      style: mono(c, 11, color: c.character),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  _segment(
                    label:
                        '${l10n.studioAllSpaces} (${controller.spaces?.length ?? 0})',
                    selected: !_showLibrary,
                    onTap: () => setState(() => _showLibrary = false),
                  ),
                  const SizedBox(width: 8),
                  _segment(
                    label:
                        '${l10n.studioAllItems} (${controller.library?.length ?? 0})',
                    selected: _showLibrary,
                    onTap: () => setState(() => _showLibrary = true),
                  ),
                ],
              ),
            ),
            if (!_showLibrary)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: TextField(
                  onChanged: controller.setQuery,
                  decoration: InputDecoration(
                    hintText: l10n.studioSearchHint,
                    prefixIcon: const Icon(Icons.search, size: 18),
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            Expanded(child: _body(context)),
          ],
        );
      },
    );
  }

  Widget _segment({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final c = widget.c;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? c.characterSoft : c.surfaceSoft,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? c.character : c.surfaceEdge,
          ),
        ),
        child: Text(
          label,
          style: mono(
            c,
            11,
            color: selected ? c.character : c.ink2,
            weight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final l10n = context.l10n;
    final c = widget.c;
    final controller = widget.controller;
    if (controller.loading && controller.spaces == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_showLibrary) {
      final items = controller.library;
      if (items == null || items.isEmpty) {
        return _empty(l10n.studioEmpty);
      }
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          for (final item in items)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(15),
              decoration: _cardDecoration(c),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      item.title,
                      style: serif(c, 14, color: c.ink1),
                    ),
                  ),
                  if (item.kind.isNotEmpty)
                    Text(item.kind, style: mono(c, 10, color: c.ink3)),
                ],
              ),
            ),
        ],
      );
    }
    final spaces = controller.visibleSpaces;
    if (controller.spaces == null || spaces.isEmpty) {
      return _empty(l10n.studioEmpty);
    }
    return GridView.count(
      crossAxisCount: 2,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.15,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        for (final space in spaces) _tile(context, space),
      ],
    );
  }

  Widget _tile(BuildContext context, StudioSpace space) {
    final c = widget.c;
    return InkWell(
      onTap: () {
        Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => StudioSpaceDetailPage(
              c: c,
              controller: widget.controller,
              space: space,
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: _cardDecoration(c),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: c.characterSoft,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    Icons.auto_awesome_mosaic_outlined,
                    size: 17,
                    color: c.character,
                  ),
                ),
                const Spacer(),
                if (space.tag.isNotEmpty)
                  Text(space.tag, style: mono(c, 9.5, color: c.ink3)),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              space.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: serif(c, 14.5, color: c.ink1, weight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Text(
                space.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: mono(c, 10, color: c.ink3),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _empty(String text) {
    final c = widget.c;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: mono(c, 12, color: c.ink3),
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration(YxPalette c) => BoxDecoration(
    color: c.surfaceDeep,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: c.surfaceEdge),
  );
}
