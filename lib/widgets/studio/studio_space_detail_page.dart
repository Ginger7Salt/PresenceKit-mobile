import 'package:flutter/material.dart';

import '../../controllers/studio_controller.dart';
import '../../l10n/l10n.dart';
import '../../models/app_models.dart';
import '../../models/studio_models.dart';
import '../common_widgets.dart';
import 'studio_item_card.dart';

/// Space detail (Phase 4.1): drills in from the hub grid with a back
/// affordance. Items are read-only here; HTML/artifact items preview safely
/// via the artifact endpoint without JS execution.
class StudioSpaceDetailPage extends StatefulWidget {
  const StudioSpaceDetailPage({
    super.key,
    required this.c,
    required this.controller,
    required this.space,
  });

  final YxPalette c;
  final StudioController controller;
  final StudioSpace space;

  @override
  State<StudioSpaceDetailPage> createState() => _StudioSpaceDetailPageState();
}

class _StudioSpaceDetailPageState extends State<StudioSpaceDetailPage> {
  late Future<List<StudioItem>?> _itemsFuture;

  @override
  void initState() {
    super.initState();
    _itemsFuture = widget.controller.loadSpaceItems(widget.space.id);
  }

  void _reload() {
    setState(() {
      _itemsFuture = widget.controller.loadSpaceItems(widget.space.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = widget.c;
    return Scaffold(
      backgroundColor: c.surface,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              height: 58,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.surfaceEdge)),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: l10n.studioBackToHub,
                    icon: Icon(Icons.arrow_back, size: 19, color: c.ink2),
                  ),
                  Expanded(
                    child: Text(
                      widget.space.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: serif(
                        c,
                        16,
                        color: c.ink1,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _reload,
                    tooltip: l10n.retryAction,
                    icon: Icon(Icons.refresh, size: 19, color: c.ink2),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<List<StudioItem>?>(
                future: _itemsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.studioLoadFailed,
                              textAlign: TextAlign.center,
                              style: mono(c, 12, color: c.ink3),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton(
                              onPressed: _reload,
                              child: Text(l10n.retryAction),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  final items = snapshot.data;
                  if (items == null || items.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(
                          l10n.studioItemsEmpty,
                          textAlign: TextAlign.center,
                          style: mono(c, 12, color: c.ink3),
                        ),
                      ),
                    );
                  }
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                    children: [
                      for (final item in items)
                        StudioItemCard(
                          c: c,
                          controller: widget.controller,
                          item: item,
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
