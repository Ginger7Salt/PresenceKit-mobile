class ToolActivity {
  const ToolActivity({
    required this.eventId,
    required this.chainId,
    required this.characterId,
    required this.name,
    required this.status,
    this.turnId,
    this.requestId,
    this.seq,
  });
  final String eventId;
  final String chainId;
  final String characterId;
  final String name;
  final String status;

  /// Turn this activity belongs to, when the server groups it into a turn
  /// (Phase B display projection). Null for standalone (e.g. autonomy)
  /// activities, which keep their own timestamp position.
  final String? turnId;

  /// Request that produced this activity, when the server provides it.
  final String? requestId;

  /// Monotonic execution order within the turn/chain, when provided.
  /// Preferred over the raw timestamp for ordering grouped activities.
  final int? seq;

  static ToolActivity? tryParse(Object? value) {
    if (value is! Map || value['source'] != 'reality') return null;
    String field(String key) =>
        value[key] is String ? (value[key] as String).trim() : '';
    if (field('event_id').isEmpty ||
        field('tool_name').isEmpty ||
        field('char_id').isEmpty) {
      return null;
    }
    return ToolActivity(
      eventId: field('event_id'),
      chainId: field('chain_id'),
      characterId: field('char_id'),
      name: field('tool_name'),
      status: field('status'),
      turnId: field('turn_id').isEmpty ? null : field('turn_id'),
      requestId: field('request_id').isEmpty ? null : field('request_id'),
      seq: value['seq'] is num ? (value['seq'] as num).toInt() : null,
    );
  }

  bool sameChain(ToolActivity? other) =>
      other != null &&
      chainId.isNotEmpty &&
      chainId == other.chainId &&
      characterId == other.characterId;
}
