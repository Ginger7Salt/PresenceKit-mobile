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
import 'model_helpers.dart';

class ActivityChatResult {
  const ActivityChatResult({required this.sessionId, required this.reply});

  factory ActivityChatResult.fromJson(Map<String, dynamic> json) {
    return ActivityChatResult(
      sessionId: (json['session_id'] ?? '').toString(),
      reply: (json['reply'] ?? '').toString(),
    );
  }

  final String sessionId;
  final String reply;
}

class ReadingState {
  const ReadingState({
    required this.sessionId,
    required this.title,
    required this.currentPage,
    required this.totalPages,
    required this.status,
  });

  factory ReadingState.fromJson(Map<String, dynamic> json) {
    return ReadingState(
      sessionId: json['session_id']?.toString(),
      title: json['title']?.toString(),
      currentPage: modelActInt(json['current_page']),
      totalPages: modelActInt(json['total_pages']),
      status: (json['status'] ?? 'idle').toString(),
    );
  }

  final String? sessionId;
  final String? title;
  final int currentPage;
  final int totalPages;
  final String status;

  bool get isActive => status == 'active' && sessionId != null;
}

class ReadingPageResult {
  const ReadingPageResult({
    required this.page,
    required this.totalPages,
    required this.text,
  });

  factory ReadingPageResult.fromJson(Map<String, dynamic> json) {
    return ReadingPageResult(
      page: modelActInt(json['page']),
      totalPages: modelActInt(json['total_pages']),
      text: (json['text'] ?? '').toString(),
    );
  }

  final int page;
  final int totalPages;
  final String text;
}

class ReadingLibraryBook {
  const ReadingLibraryBook({
    required this.bookId,
    required this.filename,
    required this.title,
    required this.category,
    required this.totalPages,
    required this.sizeBytes,
  });

  factory ReadingLibraryBook.fromJson(Map<String, dynamic> json) {
    return ReadingLibraryBook(
      bookId: (json['book_id'] ?? '').toString(),
      filename: (json['filename'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      category: (json['category'] ?? '未分类').toString(),
      totalPages: json['total_pages'] == null
          ? null
          : modelActInt(json['total_pages']),
      sizeBytes: modelActInt(json['size_bytes']),
    );
  }

  final String bookId;
  final String filename;
  final String title;
  final String category;
  final int? totalPages;
  final int sizeBytes;
}

class GomokuState {
  const GomokuState({
    required this.sessionId,
    required this.board,
    required this.currentTurn,
    required this.winner,
    required this.status,
    required this.pendingAiTurn,
  });

  factory GomokuState.fromJson(Map<String, dynamic> json) {
    final rawBoard = json['board'];
    var board = const <List<String?>>[];
    if (rawBoard is List) {
      board = rawBoard
          .whereType<List>()
          .map(
            (row) =>
                row.map((cell) => cell?.toString()).toList(growable: false),
          )
          .toList(growable: false);
    }
    return GomokuState(
      sessionId: json['session_id']?.toString(),
      board: board,
      currentTurn: (json['current_turn'] ?? '').toString(),
      winner: json['winner']?.toString(),
      status: (json['status'] ?? 'idle').toString(),
      pendingAiTurn: json['pending_ai_turn'] == true,
    );
  }

  final String? sessionId;
  final List<List<String?>> board;
  final String currentTurn;
  final String? winner;
  final String status;
  final bool pendingAiTurn;

  bool get isActive => status == 'active' && sessionId != null;
}

class ChessState {
  const ChessState({
    required this.sessionId,
    required this.fen,
    required this.turn,
    required this.result,
    required this.status,
    required this.pendingAiTurn,
  });

  factory ChessState.fromJson(Map<String, dynamic> json) {
    return ChessState(
      sessionId: json['session_id']?.toString(),
      fen: (json['fen'] ?? '').toString(),
      turn: (json['turn'] ?? 'white').toString(),
      result: json['result']?.toString(),
      status: (json['status'] ?? 'idle').toString(),
      pendingAiTurn: json['pending_ai_turn'] == true,
    );
  }

  final String? sessionId;
  final String fen;
  final String turn;
  final String? result;
  final String status;
  final bool pendingAiTurn;

  bool get isActive => status == 'active' && sessionId != null;
}

class DreamSeedState {
  const DreamSeedState({
    required this.active,
    required this.sessionId,
    required this.hasSeed,
    required this.seedPreview,
  });

  factory DreamSeedState.fromJson(Map<String, dynamic> json) {
    return DreamSeedState(
      active: json['active'] == true,
      sessionId: json['session_id']?.toString(),
      hasSeed: json['has_seed'] == true,
      seedPreview: (json['seed_preview'] ?? '').toString(),
    );
  }

  final bool active;
  final String? sessionId;
  final bool hasSeed;
  final String seedPreview;
}

// ── W8：群聊 Stage ────────────────────────────────────────────────────────────

class ActivityCurrentState {
  const ActivityCurrentState({required this.text, required this.arc});

  factory ActivityCurrentState.fromJson(Map<String, dynamic> json) {
    return ActivityCurrentState(
      text: (json['text'] ?? '').toString(),
      arc: json['arc']?.toString(),
    );
  }

  final String text;
  final String? arc;
}

class MoodStateSnapshot {
  const MoodStateSnapshot({
    required this.current,
    required this.intensity,
    this.hasSignal = true,
  });

  factory MoodStateSnapshot.fromJson(Map<String, dynamic> json) {
    final intensity = json['intensity'];
    return MoodStateSnapshot(
      current: (json['current'] ?? '').toString(),
      hasSignal: json['has_signal'] is bool
          ? json['has_signal'] == true
          : (json['current'] ?? '').toString().isNotEmpty,
      intensity: intensity is num
          ? intensity.toDouble()
          : double.tryParse((intensity ?? '0').toString()) ?? 0,
    );
  }

  final String current;
  final double intensity;
  final bool hasSignal;
}
