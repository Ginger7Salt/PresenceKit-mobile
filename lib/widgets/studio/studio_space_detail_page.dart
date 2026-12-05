import 'package:flutter/material.dart';

import '../../controllers/studio_controller.dart';
import '../../l10n/l10n.dart';
import '../../models/app_models.dart';
import '../../models/studio_models.dart';
import '../common_widgets.dart';

/// Space detail (Phase 4.1): drills in from the hub grid with a back
/// affordance. Items are read-only here; HTML items are listed but not
/// executed — this repo ships no WebView, and the strict-CSP sandbox
/// preview stays on the chat artifact path until a bridge-free renderer
/// is introduced. No JS bridge is ever injected.
class StudioSpaceDetailPage extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final l10n = context.l10n;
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
                      space.title,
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
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<List<StudioItem>?>(
                future: controller.loadSpaceItems(space.id),
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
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
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: c.surfaceDeep,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: c.surfaceEdge),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                item.kind == 'html'
                                    ? Icons.web_asset_outlined
                                    : Icons.description_outlined,
                                size: 18,
                                color: c.character,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  item.title,
                                  style: serif(c, 14, color: c.ink1),
                                ),
                              ),
                              if (item.kind.isNotEmpty)
                                Text(
                                  item.kind,
                                  style: mono(c, 10, color: c.ink3),
                                ),
                            ],
                          ),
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
