/// Studio / spaces data shapes (Phase 4.1), parsed from the user-side
/// `/spaces` and `/studio/library` endpoints. No UI dependencies here.
class StudioSpace {
  const StudioSpace({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.tag = '',
    this.owner = '',
  });

  final String id;
  final String title;
  final String subtitle;
  final String tag;
  final String owner;

  static StudioSpace? fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? '').toString();
    if (id.isEmpty) return null;
    return StudioSpace(
      id: id,
      title: (json['title'] ?? json['name'] ?? id).toString(),
      subtitle: (json['subtitle'] ?? json['summary'] ?? '').toString(),
      tag: (json['tag'] ?? json['kind'] ?? '').toString(),
      owner: (json['owner'] ?? '').toString(),
    );
  }
}

class StudioItem {
  const StudioItem({
    required this.id,
    required this.title,
    this.kind = '',
    this.spaceId = '',
    this.html = '',
  });

  final String id;
  final String title;
  final String kind;
  final String spaceId;

  /// Raw HTML payload for `html` items; rendered only inside the strict
  /// CSP sandbox (no bridge, no external loads).
  final String html;

  static StudioItem? fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? '').toString();
    if (id.isEmpty) return null;
    return StudioItem(
      id: id,
      title: (json['title'] ?? json['name'] ?? id).toString(),
      kind: (json['kind'] ?? json['type'] ?? '').toString(),
      spaceId: (json['space_id'] ?? json['spaceId'] ?? '').toString(),
      html: (json['html'] ?? json['content_html'] ?? '').toString(),
    );
  }
}
