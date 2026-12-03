// Domain model split from app_models.dart (Phase 2). Class bodies are
// verbatim; only the private top-level helpers were renamed to internal
// names in model_helpers.dart so sibling model files can share them.

import 'dart:convert';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import 'chat_artifact.dart';
import 'chat_history_display.dart';
import 'screen_context.dart';
import 'tool_activity.dart';
import 'chat_models.dart';
import 'model_helpers.dart';

class DreamState {
  const DreamState({
    required this.status,
    required this.sceneLabel,
    required this.emotionLabel,
    required this.dreamStability,
    required this.dreamDepth,
  });

  final String status;
  final String sceneLabel;
  final String emotionLabel;
  final int? dreamStability;
  final int? dreamDepth;

  bool get isActive =>
      status == 'DREAM_ACTIVE' || status == 'DREAM_EXIT_REQUESTED';

  factory DreamState.fromJson(Map<String, dynamic> json) {
    int? number(Object? value) {
      if (value is num) return value.round();
      return int.tryParse(value?.toString() ?? '');
    }

    return DreamState(
      status: json['status']?.toString() ?? 'REALITY_CHAT',
      sceneLabel:
          json['scene_label']?.toString() ??
          json['scene_state']?.toString() ??
          '梦境边缘',
      emotionLabel: json['emotion_label']?.toString() ?? '未命名',
      dreamStability: number(json['dream_stability']),
      dreamDepth: number(json['dream_depth']),
    );
  }
}

class DreamChatResponse {
  const DreamChatResponse({
    required this.reply,
    required this.exitAccepted,
    required this.forceExited,
    required this.error,
    this.segments = const [],
    this.segmentedContent,
  });

  final String reply;
  final bool exitAccepted;
  final bool forceExited;
  final String? error;
  final List<NarrativeSegment> segments;
  final String? segmentedContent;

  factory DreamChatResponse.fromJson(Map<String, dynamic> json) {
    final rawSegments = json['segments'];
    return DreamChatResponse(
      reply: json['reply']?.toString() ?? '',
      exitAccepted: json['exit_accepted'] == true,
      forceExited: json['force_exited'] == true,
      error: json['error']?.toString(),
      segments: rawSegments is List
          ? [
              for (final entry in rawSegments)
                if (entry is Map)
                  NarrativeSegment.fromJson(Map<String, dynamic>.from(entry)),
            ]
          : const [],
      segmentedContent: json['segmented_content']?.toString(),
    );
  }
}

class PromptAssetOption {
  const PromptAssetOption({required this.id, required this.label});

  final String id;
  final String label;

  factory PromptAssetOption.fromJson(Object? value) {
    if (value is String) return PromptAssetOption(id: value, label: value);
    final json = value is Map ? Map<String, dynamic>.from(value) : const {};
    final id = json['id']?.toString() ?? '';
    return PromptAssetOption(id: id, label: json['label']?.toString() ?? id);
  }
}

class PromptAssets {
  const PromptAssets({required this.characters, required this.activeCharacter});

  final List<PromptAssetOption> characters;
  final String activeCharacter;

  factory PromptAssets.fromJson(Map<String, dynamic> json) {
    List<PromptAssetOption> options(Object? value) => value is List
        ? value
              .map(PromptAssetOption.fromJson)
              .where((item) => item.id.isNotEmpty)
              .toList(growable: false)
        : const [];
    final active = json['active'] is Map
        ? Map<String, dynamic>.from(json['active'] as Map)
        : const <String, dynamic>{};
    return PromptAssets(
      characters: options(json['characters']),
      activeCharacter: active['active_character']?.toString() ?? '',
    );
  }
}

/// 与 desktop EntryManager 对齐的世界书条目：desktop 用 `keyword` 关键词组作为
/// 展示名(而非独立的 label 字段),`enabled` 是条目自身的勾选状态。
class LoreEntry {
  const LoreEntry({
    required this.id,
    required this.keyword,
    required this.content,
    required this.enabled,
    required this.regex,
    required this.insertionOrder,
  });

  factory LoreEntry.fromJson(Map<String, dynamic> json) {
    final keywordRaw = json['keyword'];
    return LoreEntry(
      id: json['id']?.toString() ?? '',
      keyword: keywordRaw is List
          ? keywordRaw.map((item) => item.toString()).toList(growable: false)
          : const [],
      content: json['content']?.toString() ?? '',
      enabled: json['enabled'] != false,
      regex: json['regex'] == true,
      insertionOrder: (json['insertion_order'] as num?)?.toInt() ?? 100,
    );
  }

  final String id;
  final List<String> keyword;
  final String content;
  final bool enabled;
  final bool regex;
  final int insertionOrder;

  String get displayLabel => keyword.isNotEmpty ? keyword.join(', ') : id;

  Map<String, dynamic> toJson({bool? enabled}) => {
    'keyword': keyword,
    'content': content,
    'enabled': enabled ?? this.enabled,
    'regex': regex,
    'insertion_order': insertionOrder,
  };
}

/// 与 desktop EntryManager 对齐的破限条目：`title` 是展示名,`enabled` 是条目
/// 自身的勾选状态(不是 /settings/prompt-assets 那套聚合 enabled_jailbreaks)。
class JailbreakEntry {
  const JailbreakEntry({
    required this.id,
    required this.title,
    required this.content,
    required this.enabled,
    required this.layer,
  });

  factory JailbreakEntry.fromJson(Map<String, dynamic> json) {
    return JailbreakEntry(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      enabled: json['enabled'] != false,
      layer: (json['layer'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String title;
  final String content;
  final bool enabled;
  final int layer;

  String get displayLabel => title.isNotEmpty ? title : id;

  Map<String, dynamic> toJson({bool? enabled}) => {
    'title': title,
    'content': content,
    'enabled': enabled ?? this.enabled,
    'layer': layer,
  };
}

class DreamSettings {
  const DreamSettings({
    required this.enableDreamLorebook,
    required this.worldLayer,
    required this.jailbreakPreset,
    List<String>? jailbreakPresets,
    this.memoryAccess = 'relationship_summary',
    this.boundaryLevel = 'body_perceptible',
    this.lucidMode = 'lucid_shared',
  }) : _jailbreakPresets = jailbreakPresets;

  final bool enableDreamLorebook;
  final String worldLayer;
  final String memoryAccess;
  final String boundaryLevel;
  final String lucidMode;
  final String jailbreakPreset;
  final List<String>? _jailbreakPresets;
  List<String> get jailbreakPresets => _jailbreakPresets ?? [jailbreakPreset];

  factory DreamSettings.fromJson(Map<String, dynamic> json) {
    return DreamSettings(
      memoryAccess: json['memory_access']?.toString() ?? 'relationship_summary',
      boundaryLevel: json['boundary_level']?.toString() ?? 'body_perceptible',
      lucidMode: json['lucid_mode']?.toString() ?? 'lucid_shared',
      enableDreamLorebook: json['enable_dream_lorebook'] != false,
      worldLayer: json['world_layer']?.toString() ?? 'reality_derived',
      jailbreakPreset: json['jailbreak_preset']?.toString() ?? 'default',
      jailbreakPresets: json['jailbreak_presets'] is List
          ? (json['jailbreak_presets'] as List).whereType<String>().toList()
          : null,
    );
  }
}

class DreamStats {
  const DreamStats({
    required this.totalValid,
    required this.totalArchived,
    required this.lastDreamAt,
  });

  factory DreamStats.fromJson(Map<String, dynamic> json) {
    final lastAt = json['last_dream_at'];
    return DreamStats(
      totalValid: modelActInt(json['total_valid']),
      totalArchived: modelActInt(json['total_archived']),
      lastDreamAt: lastAt is num ? lastAt.toDouble() : null,
    );
  }

  final int totalValid;
  final int totalArchived;
  final double? lastDreamAt;
}

class DreamWakeResult {
  const DreamWakeResult({
    required this.retained,
    required this.exited,
    this.retentionText,
    this.closedNow = false,
    this.alreadyClosed = false,
    this.archiveOk,
  });

  factory DreamWakeResult.fromJson(Map<String, dynamic> json) {
    return DreamWakeResult(
      retained: json['retained'] == true,
      exited: json['exited'] == true,
      retentionText: json['retention_text']?.toString(),
      closedNow: json['closed_now'] == true,
      alreadyClosed: json['already_closed'] == true,
      archiveOk: json['archive_ok'] as bool?,
    );
  }

  final bool retained;
  final bool exited;
  final String? retentionText;
  final bool closedNow;
  final bool alreadyClosed;
  final bool? archiveOk;
  bool get confirmedClosed =>
      !retained && (closedNow || (alreadyClosed && archiveOk != false));
}
