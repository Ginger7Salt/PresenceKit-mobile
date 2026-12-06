import 'package:flutter/foundation.dart';

import '../models/app_models.dart';
import '../models/chat_artifact.dart';
import '../models/studio_models.dart';
import '../services/backend_client.dart';

/// Drives the Muse studio hub (Phase 4.1). The UI layer never touches
/// [BackendClient] directly; all network access goes through this
/// controller and `lib/services/api/studio_api.dart`.
/// Null lists mean "endpoint unavailable" and render as an honest
/// empty state — never fake spaces.
class StudioController extends ChangeNotifier {
  StudioController({
    required this.backend,
    required this.token,
    this.charId,
    this.sessionId,
    this.loadDiaryEntry,
  });

  final BackendClient Function() backend;
  final String Function() token;
  final String? Function()? charId;
  final Future<String?> Function()? sessionId;
  final Future<DiaryDetail> Function(String date)? loadDiaryEntry;

  List<StudioSpace>? spaces;
  List<StudioItem>? library;
  bool loading = false;
  String? error;
  String query = '';
  int _generation = 0;
  bool _disposed = false;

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
    if (loading || _disposed) return;
    final generation = _generation;
    final currentChar = charId?.call();
    loading = true;
    error = null;
    notifyListeners();
    try {
      final access = token();
      final results = await Future.wait([
        backend().fetchStudioSpaces(token: access, charId: currentChar),
        backend().fetchStudioItems(token: access, charId: currentChar),
      ]);
      if (_disposed || generation != _generation) return;
      spaces = results[0] as List<StudioSpace>?;
      library = results[1] as List<StudioItem>?;
    } on BackendException catch (e) {
      if (_disposed || generation != _generation) return;
      error = e.message;
    } catch (e) {
      if (_disposed || generation != _generation) return;
      error = e.toString();
    } finally {
      if (!_disposed && generation == _generation) {
        loading = false;
        notifyListeners();
      }
    }
  }

  void setQuery(String value) {
    query = value;
    notifyListeners();
  }

  Future<List<StudioItem>?> loadSpaceItems(String spaceId) => backend()
      .fetchStudioItems(
        token: token(),
        spaceId: spaceId,
        charId: charId?.call(),
      );

  Future<StudioSelfItemContent> loadSelfItem(String path) => backend()
      .fetchStudioSelfItem(
        token: token(),
        path: path,
        charId: charId?.call(),
      );

  Future<Uint8List> fetchArtifactBytes(
    ChatArtifact artifact, {
    bool preview = false,
  }) async {
    final scoped = await sessionId?.call();
    return backend().downloadChatArtifact(
      preview ? artifact.previewPath : artifact.downloadPath,
      token: token(),
      sessionId: scoped,
      maxBytes: artifact.isImage ? 25 * 1024 * 1024 : 2 * 1024 * 1024,
    );
  }

  Future<DiaryDetail?> openDiary(String date) async {
    final loader = loadDiaryEntry;
    if (loader == null) return null;
    return loader(date);
  }

  void invalidateForIdentityChange() {
    _generation++;
    spaces = null;
    library = null;
    loading = false;
    error = null;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
