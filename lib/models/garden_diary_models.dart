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

class GardenState {
  const GardenState({
    required this.slots,
    required this.harvestCount,
    required this.vaseCount,
  });

  factory GardenState.fromJson(Map<String, dynamic> json) {
    final rawSlots = json['slots'];
    return GardenState(
      slots: rawSlots is List
          ? rawSlots
                .whereType<Map>()
                .map(
                  (slot) =>
                      GardenSlot.fromJson(Map<String, dynamic>.from(slot)),
                )
                .toList(growable: false)
          : const [],
      harvestCount: json['harvest_count'] is num
          ? (json['harvest_count'] as num).toInt()
          : int.tryParse((json['harvest_count'] ?? '0').toString()) ?? 0,
      vaseCount: json['vase_count'] is num
          ? (json['vase_count'] as num).toInt()
          : int.tryParse((json['vase_count'] ?? '0').toString()) ?? 0,
    );
  }

  final List<GardenSlot> slots;
  final int harvestCount;
  final int vaseCount;
}

class GardenSlot {
  const GardenSlot({
    required this.slotKey,
    required this.flowerId,
    required this.name,
    required this.enName,
    required this.stage,
    required this.growth,
    required this.stageProgress,
    required this.moodKeys,
    required this.lastWatered,
  });

  factory GardenSlot.fromJson(Map<String, dynamic> json) {
    final rawMoods = json['mood_keys'];
    final rawLastWatered = json['last_watered'];
    return GardenSlot(
      slotKey: (json['slot_key'] ?? '').toString(),
      flowerId: (json['flower_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      enName: (json['en_name'] ?? '').toString(),
      stage: (json['stage'] ?? '').toString(),
      growth: json['growth'] is num
          ? (json['growth'] as num).toInt()
          : int.tryParse((json['growth'] ?? '0').toString()) ?? 0,
      stageProgress: json['stage_progress'] is num
          ? (json['stage_progress'] as num).toDouble()
          : double.tryParse((json['stage_progress'] ?? '0').toString()) ?? 0,
      moodKeys: rawMoods is List
          ? rawMoods.map((mood) => mood.toString()).toList(growable: false)
          : const [],
      lastWatered: rawLastWatered is num
          ? DateTime.fromMillisecondsSinceEpoch((rawLastWatered * 1000).round())
          : null,
    );
  }

  final String slotKey;
  final String flowerId;
  final String name;
  final String enName;
  final String stage;
  final int growth;
  final double stageProgress;
  final List<String> moodKeys;
  final DateTime? lastWatered;
}

class DiaryListItem {
  const DiaryListItem({
    required this.date,
    required this.title,
    required this.emotion,
  });

  factory DiaryListItem.fromJson(Map<String, dynamic> json) {
    final emotion = json['emotion'];
    return DiaryListItem(
      date: (json['date'] ?? '').toString(),
      title: (json['title'] ?? '(空)').toString(),
      emotion: emotion?.toString(),
    );
  }

  final String date;
  final String title;
  final String? emotion;
}

class DiaryDetail {
  const DiaryDetail({
    required this.date,
    required this.title,
    required this.emotion,
    required this.body,
  });

  factory DiaryDetail.fromJson(Map<String, dynamic> json) {
    final emotion = json['emotion'];
    return DiaryDetail(
      date: (json['date'] ?? '').toString(),
      title: (json['title'] ?? '(空)').toString(),
      emotion: emotion?.toString(),
      body: (json['body'] ?? '').toString(),
    );
  }

  final String date;
  final String title;
  final String? emotion;
  final String body;
}
