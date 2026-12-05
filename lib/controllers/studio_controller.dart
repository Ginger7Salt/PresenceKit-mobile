import 'package:flutter/foundation.dart';

import '../models/studio_models.dart';
import '../services/backend_client.dart';

/// Drives the Muse studio hub (Phase 4.1). The UI layer never touches
/// [BackendClient] directly; all network access goes through this
/// controller and `lib/services/api/studio_api.dart`.
/// Null lists mean "endpoint unavailable" and render as an honest
/// empty state — never fake spaces.
class StudioController extends ChangeNotifier {
  StudioController({required this.backend, required this.token});

  final BackendClient Function() backend;
  final String Function() token;

  List<StudioSpace>? spaces;
  List<StudioItem>? library;
  bool loading = false;
  String query = '';

  List<StudioSpace> get visibleSpaces {
    final all = spaces ?? const <StudioSpace>[];
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all
        .where(
          (space) =>
              space.title.toLowerCase().contains(q) ||
              space.subtitle.toLowerCase().contains(q),
        )
        .toList(growable: false);
  }

  Future<void> load() async {
    if (loading) return;
    loading = true;
    notifyListeners();
    final results = await Future.wait([
      backend().fetchStudioSpaces(token: token()),
      backend().fetchStudioItems(token: token()),
    ]);
    spaces = results[0] as List<StudioSpace>?;
    library = results[1] as List<StudioItem>?;
    loading = false;
    notifyListeners();
  }

  void setQuery(String value) {
    query = value;
    notifyListeners();
  }

  Future<List<StudioItem>?> loadSpaceItems(String spaceId) =>
      backend().fetchStudioItems(token: token(), spaceId: spaceId);

  Future<bool> createSpace(String title) async {
    final ok = await backend().createStudioSpace(
      token: token(),
      title: title,
    );
    if (ok) {
      spaces = null;
      await load();
    }
    return ok;
  }
}
