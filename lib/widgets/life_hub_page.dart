import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/app_models.dart';
import 'common_widgets.dart';

/// Life hub (Phase 2): fixed 5-way top navigation, no horizontal overflow.
/// Memory has no mobile backend yet and stays an honest empty state;
/// the other four entries mount the existing real pages via routing.
class LifeHubPage extends StatelessWidget {
  const LifeHubPage({
    super.key,
    required this.c,
    required this.onRoute,
    required this.moodSummary,
  });

  final YxPalette c;
  final ValueChanged<AppRoute> onRoute;
  final String moodSummary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final entries = <(IconData, String, AppRoute?)>[
      (Icons.auto_awesome_outlined, l10n.lifeMemoryTab, null),
      (Icons.schedule_outlined, l10n.lifeCalendarTab, AppRoute.conversationCalendar),
      (Icons.receipt_long_outlined, l10n.lifeRecordsTab, AppRoute.lifeRecords),
      (Icons.menu_book_outlined, l10n.lifeDiaryTab, AppRoute.diary),
      (Icons.local_florist_outlined, l10n.lifeGardenTab, AppRoute.garden),
    ];
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border(bottom: BorderSide(color: c.surfaceEdge)),
          ),
          child: Row(
            children: [
              for (final entry in entries)
                Expanded(
                  child: InkWell(
                    onTap: entry.$3 == null ? null : () => onRoute(entry.$3!),
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: [
                          Icon(
                            entry.$1,
                            size: 19,
                            color: entry.$3 == null ? c.character : c.ink2,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            entry.$2,
                            style: mono(
                              c,
                              10,
                              color: entry.$3 == null ? c.character : c.ink2,
                              weight: entry.$3 == null
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: c.surfaceDeep,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.surfaceEdge),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.lifeMemoryTab,
                      style: serif(c, 15, color: c.ink1, weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    if (moodSummary.isNotEmpty)
                      Text(moodSummary, style: mono(c, 11, color: c.ink2)),
                    const SizedBox(height: 6),
                    Text(
                      l10n.lifeMemoryEmpty,
                      style: mono(c, 11, color: c.ink3),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
