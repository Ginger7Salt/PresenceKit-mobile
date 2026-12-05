import 'package:flutter/material.dart';

import '../controllers/capability_status_controller.dart';
import '../l10n/l10n.dart';
import '../models/app_models.dart';
import 'common_widgets.dart';

/// Read-only MCP capability grid (Phase 3.1): lit = connected, dimmed
/// dashed = not started. Data comes from GET /capabilities/mcp via
/// [CapabilityStatusController]; an unavailable endpoint shows the
/// honest unavailable note instead of fabricated states.
class McpSection extends StatelessWidget {
  const McpSection({super.key, required this.c, required this.controller});

  final YxPalette c;
  final CapabilityStatusController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final items = controller.capabilities;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.mcpSectionTitle,
              style: serif(c, 15, color: c.ink1, weight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            if (controller.loading)
              const Center(child: CircularProgressIndicator())
            else if (items == null)
              Text(
                l10n.mcpUnavailable,
                style: mono(c, 11, color: c.ink3),
              )
            else
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.6,
                children: [
                  for (final item in items)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: item.connected ? c.surfaceDeep : c.surfaceSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: item.connected ? c.character : c.surfaceEdge,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: item.connected ? c.ok : c.ink3,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                item.connected
                                    ? l10n.mcpConnected
                                    : l10n.mcpNotStarted,
                                style: mono(
                                  c,
                                  9.5,
                                  color: item.connected ? c.ok : c.ink3,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            item.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: serif(
                              c,
                              13.5,
                              color: item.connected ? c.ink1 : c.ink3,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}
