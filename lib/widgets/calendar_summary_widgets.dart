import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../l10n/l10n.dart';
import '../models/app_models.dart';
import '../models/conversation_calendar.dart';

import 'common_widgets.dart';
import 'conversation_presentation.dart';
import '../models/ui_layout.dart';
import 'reference_typography.dart';

class CalendarMetrics extends StatelessWidget {
  const CalendarMetrics({
    super.key,
    required this.c,
    required this.accent,
    required this.value,
    this.details = false,
  });
  final YxPalette c;
  final Color accent;
  final int? Function(String) value;
  final bool details;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final paper =
        ConversationPresentation.dailyOf(context) == DailyLayout.letter;
    final labels = {
      'chat_rounds': l.calendarRounds,
      'total_tokens': l.calendarTokens,
      'tool_calls': l.calendarTools,
      'image_views': l.calendarImages,
      if (details) ...{
        'input_tokens': l.calendarInput,
        'output_tokens': l.calendarOutput,
        'model_calls': l.calendarModels,
        'usage_missing_calls': l.calendarMissing,
      },
    };
    return LayoutBuilder(
      builder: (context, constraints) => Wrap(
        spacing: 12,
        runSpacing: 16,
        children: [
          for (final entry in labels.entries)
            SizedBox(
              width: (constraints.maxWidth - 12) / 2,
              child: Container(
                padding: paper ? const EdgeInsets.all(12) : EdgeInsets.zero,
                decoration: paper
                    ? BoxDecoration(
                        color: c.surfaceSoft,
                        border: Border(
                          bottom: BorderSide(color: c.surfaceEdge),
                        ),
                      )
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value(entry.key)?.toString() ?? '—',
                      style: paper
                          ? referenceSerif(c, 27, color: accent)
                          : TextStyle(
                              color: accent,
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
                            ),
                    ),
                    Text(
                      entry.value,
                      style: TextStyle(color: c.ink2, fontSize: 12),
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

class CalendarHeatmap extends StatelessWidget {
  const CalendarHeatmap({
    super.key,
    required this.c,
    required this.accent,
    required this.data,
    required this.period,
    required this.selected,
    required this.onSelect,
  });
  final YxPalette c;
  final Color accent;
  final ConversationCalendar data;
  final String period;
  final String? selected;
  final ValueChanged<ConversationDay> onSelect;
  @override
  Widget build(BuildContext context) {
    final peak = data.days.fold<int>(1, (n, d) => math.max(n, d.rounds ?? 0));
    Widget cell(ConversationDay day, {bool compact = false}) {
      final count = day.rounds;
      final future = day.coverage == 'future';
      final unknown = count == null && !future;
      final strength = count == null || count == 0
          ? 0.0
          : .25 + .75 * math.sqrt(count / peak);
      final fill = Color.lerp(c.surfaceSoft, accent, strength)!;
      final ink = fill.computeLuminance() > .4 ? Colors.black87 : Colors.white;
      return Semantics(
        button: !future,
        selected: selected == day.date,
        label:
            '${day.date}, ${context.l10n.calendarRounds}: ${count ?? context.l10n.calendarUnknown}',
        child: Tooltip(
          message: '${day.date} · ${count ?? '—'}',
          child: InkWell(
            onTap: future ? null : () => onSelect(day),
            borderRadius: BorderRadius.circular(compact ? 3 : 9),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: future ? c.surface : fill,
                borderRadius: BorderRadius.circular(compact ? 3 : 9),
                border: Border.all(
                  color: selected == day.date
                      ? c.ink1
                      : unknown
                      ? c.ink3
                      : c.surfaceEdge,
                  width: selected == day.date ? 2 : 1,
                ),
              ),
              child: compact
                  ? (unknown
                        ? Text(
                            '·',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: c.ink2, fontSize: 10),
                          )
                        : null)
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${DateTime.parse(day.date).day}',
                          style: TextStyle(
                            color: future ? c.ink3 : ink,
                            fontSize: 13,
                          ),
                        ),
                        if (period == 'day' || period == 'week')
                          Text(
                            count?.toString() ?? '—',
                            style: TextStyle(color: ink, fontSize: 11),
                          ),
                        if (unknown)
                          Text('—', style: TextStyle(color: ink, fontSize: 9)),
                      ],
                    ),
            ),
          ),
        ),
      );
    }

    Widget month(List<ConversationDay> days, {bool compact = false}) {
      if (days.isEmpty) return const SizedBox.shrink();
      final offset = DateTime.parse(days.first.date).weekday - 1;
      final gap = compact ? 3.0 : 5.0;
      final cells = <Widget>[
        for (var i = 0; i < offset; i++) const SizedBox.shrink(),
        for (final day in days) cell(day, compact: compact),
      ];
      final rows = <Widget>[];
      for (var i = 0; i < cells.length; i += 7) {
        rows.add(
          Padding(
            padding: EdgeInsets.only(bottom: i + 7 < cells.length ? gap : 0),
            child: Row(
              children: [
                for (var j = 0; j < 7; j++) ...[
                  if (j > 0) SizedBox(width: gap),
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: i + j < cells.length
                          ? cells[i + j]
                          : const SizedBox.shrink(),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }
      return Column(children: rows);
    }

    if (period == 'year') {
      return LayoutBuilder(
        builder: (context, constraints) => Wrap(
          spacing: 16,
          runSpacing: 18,
          children: [
            for (var m = 1; m <= 12; m++)
              SizedBox(
                width: (constraints.maxWidth - 16) / 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      MaterialLocalizations.of(context).formatMonthYear(
                        DateTime(DateTime.parse(data.start).year, m),
                      ),
                      style: mono(c, 11),
                    ),
                    const SizedBox(height: 6),
                    month(
                      data.days
                          .where((d) => DateTime.parse(d.date).month == m)
                          .toList(),
                      compact: true,
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    }
    if (period == 'day') {
      return SizedBox(height: 100, child: cell(data.days.first));
    }
    final weekdays = MaterialLocalizations.of(context).narrowWeekdays;
    return Column(
      children: [
        Row(
          children: [
            for (var i = 1; i <= 7; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    weekdays[i % 7],
                    textAlign: TextAlign.center,
                    style: mono(c, 11),
                  ),
                ),
              ),
          ],
        ),
        month(data.days),
      ],
    );
  }
}
