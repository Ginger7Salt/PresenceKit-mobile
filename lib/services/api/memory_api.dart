import '../../models/memory_models.dart';
import 'backend_transport.dart';

/// Read-only memory summary and today-moments endpoints aligned with desktop
/// `private_space.rs`: `/memory/{owner_id}/mid-term`,
/// `/memory/{owner_id}/episodic`, and `/moments/today`.
mixin BackendMemoryApi on BackendTransportCore {
  Future<List<MemorySummary>> loadPrivateMemories({
    required String token,
    required String ownerId,
    String? charId,
    String? sessionId,
  }) async {
    final safeOwner = ownerId.trim();
    if (safeOwner.isEmpty) {
      throw const BackendException('owner_scope_unavailable');
    }
    final query = BackendTransportCore.charQueryInternal(charId);
    final encodedOwner = Uri.encodeComponent(safeOwner);
    final results = await Future.wait([
      requestInternal(
        '/memory/$encodedOwner/mid-term$query',
        token: token,
        sessionId: sessionId,
      ),
      requestInternal(
        '/memory/$encodedOwner/episodic$query',
        token: token,
        sessionId: sessionId,
      ),
    ]);
    final events = results[0]['events'];
    final entries = results[1]['entries'];
    return MemorySummary.mergeFromResponses(
      midTermEvents: events is List ? events : const [],
      episodicEntries: entries is List ? entries : const [],
    );
  }

  Future<TodayMoments> loadTodayMoments({
    required String token,
    String? charId,
    String? sessionId,
  }) async {
    try {
      final query = BackendTransportCore.charQueryInternal(charId);
      final result = await requestInternal(
        '/moments/today$query',
        token: token,
        sessionId: sessionId,
      );
      return TodayMoments.fromJson(result);
    } on BackendException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 405 || e.statusCode == 501) {
        return const TodayMoments(date: '', moments: []);
      }
      rethrow;
    }
  }
}
