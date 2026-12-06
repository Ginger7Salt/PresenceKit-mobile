import 'garden_diary_models.dart';

/// Memory summaries and today's moments models aligned with desktop
/// `privateSpaceData.ts` and backend `/memory/{user_id}/mid-term|episodic` +
/// `/moments/today`. Only identity, time, and summary cross here.
DateTime? parseMemoryTimestamp(Object? value) {
  if (value is num && value.isFinite) {
    final raw = value.toDouble();
    if (raw <= 0) return null;
    final ms = raw < 1e12 ? (raw * 1000).round() : raw.round();
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }
  if (value is String && value.trim().isNotEmpty) {
    return DateTime.tryParse(value.trim())?.toLocal();
  }
  return null;
}

class MemorySummary {
  const MemorySummary({
    required this.id,
    required this.summary,
    required this.source,
    this.at,
  });

  final String id;
  final String summary;
  final String source; // 'mid-term' | 'episodic'
  final DateTime? at;

  static List<MemorySummary> mergeFromResponses({
    required List<dynamic> midTermEvents,
    required List<dynamic> episodicEntries,
  }) {
    final items = <MemorySummary>[];
    for (var i = 0; i < midTermEvents.length; i++) {
      final raw = midTermEvents[i];
      if (raw is! Map) continue;
      final text = (raw['summary'] ?? '').toString().trim();
      if (text.isEmpty) continue;
      final id = (raw['id'] ?? raw['mid_id'] ?? i).toString();
      items.add(
        MemorySummary(
          id: 'mid-term:$id',
          summary: text,
          source: 'mid-term',
          at: parseMemoryTimestamp(
            raw['occurred_at'] ?? raw['ts'] ?? raw['timestamp'],
          ),
        ),
      );
    }
    for (var i = 0; i < episodicEntries.length; i++) {
      final raw = episodicEntries[i];
      if (raw is! Map) continue;
      final text = (raw['narrative_summary'] ?? raw['summary'] ?? '')
          .toString()
          .trim();
      if (text.isEmpty) continue;
      final id = (raw['id'] ?? i).toString();
      items.add(
        MemorySummary(
          id: 'episodic:$id',
          summary: text,
          source: 'episodic',
          at: parseMemoryTimestamp(
            raw['occurred_at'] ?? raw['ts'] ?? raw['timestamp'],
          ),
        ),
      );
    }
    items.sort((a, b) {
      final left = a.at?.millisecondsSinceEpoch ?? 0;
      final right = b.at?.millisecondsSinceEpoch ?? 0;
      return right.compareTo(left);
    });
    return items;
  }
}

class TodayMoment {
  const TodayMoment({
    required this.kind,
    required this.title,
    required this.summary,
    required this.ref,
    this.at,
  });

  final String kind; // 'diary' | 'artifact' | 'space'
  final String title;
  final String summary;
  final String ref;
  final DateTime? at;

  static TodayMoment? fromJson(Map<String, dynamic> json) {
    final kind = (json['kind'] ?? '').toString().trim();
    if (kind != 'diary' && kind != 'artifact' && kind != 'space') return null;
    final title = (json['title'] ?? '').toString();
    final summary = (json['summary'] ?? '').toString();
    final ref = (json['ref'] ?? '').toString();
    if (title.isEmpty && summary.isEmpty) return null;
    return TodayMoment(
      kind: kind,
      title: title,
      summary: summary,
      ref: ref,
      at: parseMemoryTimestamp(json['at']),
    );
  }
}

class TodayMoments {
  const TodayMoments({required this.date, required this.moments});

  final String date;
  final List<TodayMoment> moments;

  factory TodayMoments.fromJson(Map<String, dynamic> json) {
    final rawMoments = json['moments'];
    final items = rawMoments is List
        ? rawMoments
              .whereType<Map>()
              .map(
                (entry) =>
                    TodayMoment.fromJson(Map<String, dynamic>.from(entry)),
              )
              .whereType<TodayMoment>()
              .toList(growable: false)
        : const <TodayMoment>[];
    final sorted = List<TodayMoment>.of(items)
      ..sort(
        (a, b) => (b.at?.millisecondsSinceEpoch ?? 0).compareTo(
          a.at?.millisecondsSinceEpoch ?? 0,
        ),
      );
    return TodayMoments(
      date: (json['date'] ?? '').toString(),
      moments: sorted,
    );
  }
}

/// One short excerpt from the latest diary entry, matching desktop `diaryNote`.
String? extractDiaryNote(List<DiaryListItem> entries) {
  for (final entry in entries) {
    final source = (entry.feeling.trim().isNotEmpty ? entry.feeling : entry.title)
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ');
    if (source.isEmpty || source == '(空)') continue;
    final sentenceMatch =
        RegExp(r'^.*?[。！？.!?](?:[”」])?').firstMatch(source)?.group(0) ??
        source;
    return sentenceMatch.length > 90
        ? '${sentenceMatch.substring(0, 89)}…'
        : sentenceMatch;
  }
  return null;
}
