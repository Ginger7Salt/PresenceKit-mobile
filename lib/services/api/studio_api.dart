import '../../models/studio_models.dart';
import 'backend_transport.dart';

/// User-side Muse spaces endpoints (Phase 4.1): `/spaces`,
/// `/spaces/{id}/items`, `/studio/library`. Read-only from the user's
/// side: spaces belong to the character, who creates them — the user
/// only views and organises what already exists, so there is no
/// space-creation call here. Every call degrades to null when the backend
/// has not deployed these endpoints yet, so the UI can show an honest
/// empty state instead of fabricated spaces.
mixin BackendStudioApi on BackendTransportCore {
  Future<List<StudioSpace>?> fetchStudioSpaces({required String token}) async {
    try {
      final result = await requestInternal('/spaces', token: token);
      final raw = result['spaces'] ?? result['items'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((item) => StudioSpace.fromJson(Map<String, dynamic>.from(item)))
          .whereType<StudioSpace>()
          .toList(growable: false);
    } catch (_) {
      return null;
    }
  }

  Future<List<StudioItem>?> fetchStudioItems({
    required String token,
    String? spaceId,
  }) async {
    try {
      final path = spaceId == null
          ? '/studio/library'
          : '/spaces/${Uri.encodeComponent(spaceId)}/items';
      final result = await requestInternal(path, token: token);
      final raw = result['items'] ?? result['library'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((item) => StudioItem.fromJson(Map<String, dynamic>.from(item)))
          .whereType<StudioItem>()
          .toList(growable: false);
    } catch (_) {
      return null;
    }
  }

}
