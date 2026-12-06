import 'package:flutter/foundation.dart';

import '../models/app_models.dart';
import '../models/memory_models.dart';
import '../models/session_scope.dart';
import '../services/backend_client.dart';

/// Drives the Memory tab inside [LifeHubPage], aligned with desktop
/// `MemoriesSection` + `private_space.rs`.
class MemoryController extends ChangeNotifier {
  MemoryController({
    required BackendClient Function() backend,
    required String? Function() token,
    required String? Function() charId,
    required String? Function() ownerId,
    Future<PresenceSessionGrant?> Function({
      required String charId,
      bool force,
    })?
    resolveSession,
    Future<List<DiaryListItem>> Function()? loadDiaryList,
  }) : _backend = backend,
       _token = token,
       _charId = charId,
       _ownerId = ownerId,
       _resolveSession = resolveSession,
       _loadDiaryList = loadDiaryList;

  final BackendClient Function() _backend;
  final String? Function() _token;
  final String? Function() _charId;
  final String? Function() _ownerId;
  final Future<PresenceSessionGrant?> Function({
    required String charId,
    bool force,
  })?
  _resolveSession;
  final Future<List<DiaryListItem>> Function()? _loadDiaryList;

  List<MemorySummary> memories = const [];
  List<TodayMoment> moments = const [];
  int diaryCount = 0;
  String? diaryNote;
  bool loading = false;
  bool loaded = false;
  String? error;
  bool _disposed = false;
  int _generation = 0;

  int get todayCount {
    final now = DateTime.now();
    return memories.where((item) {
      final at = item.at;
      return at != null &&
          at.year == now.year &&
          at.month == now.month &&
          at.day == now.day;
    }).length;
  }

  Future<void> load({bool silent = false}) async {
    final access = _token()?.trim();
    if (loading || _disposed || access == null || access.isEmpty) return;
    final generation = _generation;
    loading = true;
    if (!silent) error = null;
    notifyListeners();
    try {
      var targetChar = _charId()?.trim();
      PresenceSessionGrant? grant;
      if (targetChar != null &&
          targetChar.isNotEmpty &&
          _resolveSession != null) {
        grant = await _resolveSession(charId: targetChar, force: false);
      }
      if (_disposed || generation != _generation) return;
      final resolvedOwner = (grant?.ownerId.trim().isNotEmpty == true)
          ? grant!.ownerId.trim()
          : (_ownerId()?.trim() ?? '');
      final resolvedChar = (grant?.charId.trim().isNotEmpty == true)
          ? grant!.charId.trim()
          : (targetChar ?? '');
      if (resolvedOwner.isEmpty) {
        throw const BackendException('owner_scope_unavailable');
      }
      final results = await Future.wait<Object?>([
        _backend().loadPrivateMemories(
          token: access,
          ownerId: resolvedOwner,
          charId: resolvedChar.isEmpty ? null : resolvedChar,
          sessionId: grant?.sessionId,
        ),
        _backend()
            .loadTodayMoments(
              token: access,
              charId: resolvedChar.isEmpty ? null : resolvedChar,
              sessionId: grant?.sessionId,
            )
            .catchError((Object _) => const TodayMoments(date: '', moments: [])),
        (_loadDiaryList != null
                ? _loadDiaryList()
                : _backend().loadDiaryList(
                    token: access,
                    charId: resolvedChar.isEmpty ? null : resolvedChar,
                  ))
            .catchError((Object _) => const <DiaryListItem>[]),
      ]);
      if (_disposed || generation != _generation) return;
      memories = results[0] as List<MemorySummary>;
      moments = (results[1] as TodayMoments).moments;
      final diaryEntries = results[2] as List<DiaryListItem>;
      diaryCount = diaryEntries.length;
      diaryNote = extractDiaryNote(diaryEntries);
      loaded = true;
      error = null;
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

  void invalidateForIdentityChange() {
    _generation++;
    memories = const [];
    moments = const [];
    diaryCount = 0;
    diaryNote = null;
    loading = false;
    loaded = false;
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
