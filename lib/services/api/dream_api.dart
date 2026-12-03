import '../../models/conversation_calendar.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../models/app_models.dart'
    show
        ActivityChatResult,
        ActivityCurrentState,
        BackendActiveCharacter,
        BackendChatResponse,
        BackendDiagnostics,
        BackendDreamSettingsSummary,
        BackendPhoneControlStatus,
        BackendStatusSummary,
        BehaviorDecisionStatus,
        ChatLogDates,
        ChatLogDay,
        ChessState,
        DiaryDetail,
        DiaryListItem,
        DreamChatResponse,
        DreamSeedState,
        DreamSettings,
        DreamState,
        DreamStats,
        DreamWakeResult,
        GardenState,
        GomokuState,
        JailbreakEntry,
        LoreEntry,
        MobileActivationResult,
        MobilePollResult,
        MoodStateSnapshot,
        PhoneControlDebugResult,
        PromptAssets,
        PromptAssetOption,
        ReplyTarget,
        ReadingLibraryBook,
        ReadingPageResult,
        ReadingState;
import '../../models/screen_context.dart';
import '../../models/session_scope.dart';
import '../app_settings_store.dart';
import '../http_request_budget.dart';
import '../mobile_realtime_socket.dart';
import 'backend_transport.dart';

/// Domain endpoint group mixed into `BackendClient` (Phase 1 split of
/// backend_client.dart). Bodies are verbatim from the original class;
/// only references to transport-core privates were renamed to the
/// core's internal members.
mixin BackendDreamApi on BackendTransportCore {
  Future<DreamState> loadDreamState({
    required String token,
    String? charId,
  }) async {
    return DreamState.fromJson(
      await requestInternal('/dream/state${charQueryInternal(charId)}', token: token),
    );
  }

  Future<bool> enterDream({required String token, String? charId}) async {
    final cleaned = SessionScope.normalize(charId);
    final d = await requestInternal(
      '/dream/enter',
      token: token,
      method: 'POST',
      body: {if (cleaned != null) 'char_id': cleaned},
    );
    return d['ok'] == true;
  }

  Future<DreamChatResponse> sendDreamChat(
    String message, {
    required String token,
  }) async {
    return DreamChatResponse.fromJson(
      await requestInternal(
        '/dream/chat',
        token: token,
        method: 'POST',
        body: {'message': message},
        timeout: const Duration(seconds: 120),
      ),
    );
  }

  Future<DreamWakeResult> exitDream({required String token}) async {
    return DreamWakeResult.fromJson(
      await requestInternal(
        '/dream/exit',
        token: token,
        method: 'POST',
        body: const {},
      ),
    );
  }

  Future<DreamStats> loadDreamStats({
    required String token,
    String? charId,
  }) async {
    return DreamStats.fromJson(
      await requestInternal('/dream/stats${charQueryInternal(charId)}', token: token),
    );
  }

  /// 软挽留闸门：不在梦中/已经挽留过一次/未达挽留门槛 → 直接硬退（exited=true）。
  /// 否则返回 retained=true + 一句挽留台词，交给 UI 询问用户"留下"还是"还是要走"。
  Future<DreamWakeResult> dreamWake({required String token}) async {
    return DreamWakeResult.fromJson(
      await requestInternal(
        '/dream/wake',
        token: token,
        method: 'POST',
        body: const {},
      ),
    );
  }

  /// 挽留后选择"留下"：status 回到 DREAM_ACTIVE，梦境继续。
  Future<void> dreamResume({required String token}) async {
    final result = await requestInternal(
      '/dream/resume',
      token: token,
      method: 'POST',
      body: const {},
    );
    if (result['ok'] != true || result['resumed'] == false) {
      throw BackendException(
        result['error']?.toString() ?? 'Dream resume failed',
      );
    }
  }

  Future<DreamSettings> loadDreamSettings({
    required String token,
    String? charId,
  }) async {
    return DreamSettings.fromJson(
      await requestInternal('/dream/settings${charQueryInternal(charId)}', token: token),
    );
  }

  Future<List<PromptAssetOption>> loadDreamOptions({
    required String token,
    required bool worlds,
  }) async {
    final key = worlds ? 'worlds' : 'presets';
    final json = await requestInternal('/dream/$key', token: token);
    final items = json[key];
    return items is List
        ? items
              .map((item) {
                if (item is Map) {
                  return PromptAssetOption(
                    id: (item['id'] ?? item['name'] ?? '').toString(),
                    label: (item['label'] ?? item['name'] ?? item['id'] ?? '')
                        .toString(),
                  );
                }
                return PromptAssetOption.fromJson(item);
              })
              .where((o) => o.id.isNotEmpty)
              .toList()
        : [];
  }

  Future<DreamSettings> updateDreamSettings({
    required String token,
    String? charId,
    bool? enableDreamLorebook,
    String? worldLayer,
    String? jailbreakPreset,
    List<String>? jailbreakPresets,
    String? memoryAccess,
    String? boundaryLevel,
    String? lucidMode,
  }) async {
    final cleaned = SessionScope.normalize(charId);
    final decoded = await requestInternal(
      '/dream/settings',
      token: token,
      method: 'PATCH',
      body: {
        if (cleaned != null) 'char_id': cleaned,
        if (enableDreamLorebook != null)
          'enable_dream_lorebook': enableDreamLorebook,
        if (memoryAccess != null) 'memory_access': memoryAccess,
        if (boundaryLevel != null) 'boundary_level': boundaryLevel,
        if (lucidMode != null) 'lucid_mode': lucidMode,
        if (worldLayer != null) 'world_layer': worldLayer,
        if (jailbreakPreset != null) 'jailbreak_preset': jailbreakPreset,
        if (jailbreakPresets != null) 'jailbreak_presets': jailbreakPresets,
      },
    );
    final settings = decoded['settings'];
    return DreamSettings.fromJson(
      settings is Map ? Map<String, dynamic>.from(settings) : decoded,
    );
  }
}
