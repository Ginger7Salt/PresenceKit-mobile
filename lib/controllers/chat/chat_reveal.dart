import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../models/app_models.dart';
import '../../models/chat_artifact.dart';
import '../../models/inline_display.dart';
import '../../models/markdown_display.dart';
import '../../models/screen_context.dart';
import '../../models/session_scope.dart';

import 'chat_runtime_state.dart';

class ChatRevealCallbacks {
  ChatRevealCallbacks({
    required this.notifyListeners,
    required this.internalEndLocalWait,
    required this.internalConfirmOutbox,
    required this.internalCaptureScope,
    required this.internalEnqueueOutgoing,
    required this.internalDateKey,
    required this.internalNowLabel,
    required this.internalMergeIncomingRows,
    required this.internalFlushHistoryRefresh,
  });
  final void Function() notifyListeners;
  final void Function({String? requestId, bool uncertain}) internalEndLocalWait;
  final Future<void> Function(String requestId, SessionScope scope)
  internalConfirmOutbox;
  final SessionScope Function(int generation) internalCaptureScope;
  final Future<bool> Function(
    String text, {
    ReplyTarget? replyTo,
    List<PickedUploadFile> files,
    String caption,
    String? voiceReceipt,
  })
  internalEnqueueOutgoing;
  final String Function(DateTime date) internalDateKey;
  final String Function() internalNowLabel;
  final List<ChatMessage> Function(List<ChatMessage> incoming)
  internalMergeIncomingRows;
  final void Function() internalFlushHistoryRefresh;
}

class ChatReveal {
  ChatReveal(this.runtime, this.callbacks);
  final ChatRuntimeState runtime;
  final ChatRevealCallbacks callbacks;

  void skipReveal() {
    if (runtime.messageQueue.isEmpty) return;
    final pending = runtime.messageQueue.expand((batch) => batch).toList();
    runtime.messageQueue.clear();
    if (runtime.revealWake?.isCompleted == false) {
      runtime.revealWake!.complete();
    }
    if (pending.isNotEmpty) {
      runtime.sent.addAll(pending.map((m) => m.settled()));
      internalFollowIncoming(
        pending.where((message) => message.role == 'him').length,
      );
    }
    runtime.himTyping = false;
    callbacks.notifyListeners();
  }

  /// Clears failed/uncertain state on a delivered message, by local id or by
  /// the request_id the server echoed. Returns true if anything changed.
  bool internalSettleSend({int? userId, String? requestId}) {
    final accepted =
        requestId ??
        [
          ...runtime.sent,
          ...runtime.history,
        ].where((m) => m.id == userId).firstOrNull?.requestId;
    if (accepted != null && accepted.isNotEmpty) {
      callbacks.internalEndLocalWait(requestId: accepted);
      runtime.acceptedRequestIds.add(accepted);
      runtime.restoredUnknownRequestIds.remove(accepted);
      if (runtime.outboxStates.containsKey(accepted)) {
        unawaited(
          callbacks.internalConfirmOutbox(
            accepted,
            callbacks.internalCaptureScope(runtime.session.generation),
          ),
        );
      }
      while (runtime.acceptedRequestIds.length > 200) {
        runtime.acceptedRequestIds.remove(runtime.acceptedRequestIds.first);
      }
    }
    var changed = false;
    bool matches(ChatMessage m) =>
        m.role == 'you' &&
        (m.failed || m.uncertain) &&
        ((userId != null && m.id == userId) ||
            (requestId != null &&
                requestId.isNotEmpty &&
                m.requestId == requestId));
    for (final list in [runtime.sent, runtime.history]) {
      for (var i = 0; i < list.length; i++) {
        if (matches(list[i])) {
          list[i] = list[i].copyWith(failed: false, clearUncertain: true);
          changed = true;
        }
      }
    }
    return changed;
  }

  Future<void> internalSynthesizeAndPlay(String text) async {
    final token = runtime.accessToken;
    if (token == null) return;
    try {
      final voice = await runtime.backend().synthesizeMobileVoice(
        text,
        token: token,
      );
      final audioB64 = (voice['audio_b64'] ?? '').toString();
      if (audioB64.isNotEmpty) await runtime.voice.playGeneratedAudio(audioB64);
    } catch (_) {
      // 语音投递失败不能影响主消息收取；文字已经正常显示。
    }
  }

  Future<void> uploadFiles(
    List<PickedUploadFile> files, {
    required String preview,
    String message = '',
  }) async {
    if (runtime.accessToken == null || files.isEmpty) return;
    await callbacks.internalEnqueueOutgoing(
      preview,
      files: [
        for (final file in files)
          PickedUploadFile(
            name: file.name,
            bytes: Uint8List.fromList(file.bytes),
          ),
      ],
      caption: message,
    );
  }

  Future<void> internalAppendReply(
    String reply, {
    String? displayText,
    String? turnId,
  }) async {
    final parts = internalSplitSegments(reply);
    await internalAppendSegments(
      parts,
      displayParts: inlineDisplayParts(reply, displayText, parts),
      turnId: turnId,
    );
  }

  /// 逐条追加分段气泡，供同步回复路径与 mobile poll 路径共用。
  ///
  /// 若前一批分段仍在播放，新分段追加到同一队列尾部顺序播放（不并行）；
  /// 每条气泡等上一条 reveal 动画播完（按 [ChatRuntimeState.revealCps] 估算）再出现，
  /// 期间维持 [runtime.himTyping] = true。
  Future<void> internalAppendSegments(
    List<String> parts, {
    String? time,
    List<String?>? displayParts,
    String? turnId,
    DateTime? timestamp,
  }) async {
    if (parts.isEmpty) return;
    await internalAppendMessages([
      for (final entry in parts.asMap().entries)
        ChatMessage(
          role: 'him',
          text: entry.value,
          turnId: turnId,
          timestamp: timestamp,
          dateKey: timestamp == null
              ? null
              : callbacks.internalDateKey(timestamp),
          displayText: displayParts?[entry.key],
          time: time ?? callbacks.internalNowLabel(),
          animate: true,
          retainOnRefresh: true,
        ),
    ]);
  }

  Future<void> internalAppendArtifacts(
    List<ChatArtifact> artifacts, {
    String? time,
    String? turnId,
  }) {
    if (artifacts.isEmpty) return Future<void>.value();
    return internalAppendMessages([
      ChatMessage(
        role: 'him',
        text: '',
        time: time ?? callbacks.internalNowLabel(),
        turnId: turnId,
        artifacts: artifacts,
        retainOnRefresh: true,
      ),
    ]);
  }

  Future<void> internalAppendSticker(StickerPayload sticker, {String? time}) =>
      internalAppendMessages([
        ChatMessage(
          role: 'him',
          text: '',
          time: time ?? callbacks.internalNowLabel(),
          sticker: sticker,
          retainOnRefresh: true,
        ),
      ]);

  Future<void> internalAppendMessages(List<ChatMessage> messages) async {
    if (messages.isEmpty) return;
    messages = callbacks.internalMergeIncomingRows(messages);
    if (messages.isEmpty) {
      callbacks.notifyListeners();
      return;
    }
    final generation = runtime.session.generation;
    runtime.messageQueue.add(List.of(messages));
    if (runtime.session.playingSegments) return;
    runtime.session.playingSegments = true;
    final random = math.Random();
    try {
      while (runtime.messageQueue.isNotEmpty &&
          runtime.session.isCurrent(generation)) {
        final batch = runtime.messageQueue.first;
        final message = batch.removeAt(0);
        if (batch.isEmpty) runtime.messageQueue.removeAt(0);
        runtime.himTyping = false;
        runtime.sent.add(message);
        internalFollowIncoming(message.role == 'him' ? 1 : 0);
        callbacks.notifyListeners();
        if (runtime.messageQueue.isNotEmpty) {
          runtime.himTyping = true;
          callbacks.notifyListeners();
          final revealMs =
              (message.text.characters.length /
                      ChatRuntimeState.revealCps *
                      1000)
                  .round()
                  .clamp(1, 4000);
          final wake = Completer<void>();
          runtime.revealWake = wake;
          await Future.any<void>([
            Future<void>.delayed(
              Duration(milliseconds: revealMs + 100 + random.nextInt(901)),
            ),
            wake.future,
          ]);
          if (identical(runtime.revealWake, wake)) runtime.revealWake = null;
        }
      }
    } finally {
      if (runtime.session.isCurrent(generation)) {
        runtime.himTyping = false;
        runtime.session.playingSegments = false;
        callbacks.notifyListeners();
        callbacks.internalFlushHistoryRefresh();
      }
    }
  }

  void internalFollowIncoming(int unread) {
    if (!runtime.scrollController.hasClients) return;
    final position = runtime.scrollController.position;
    if (!position.hasContentDimensions) return;
    void markUnread() {
      if (unread == 0) return;
      runtime.unreadHimCount += unread;
      runtime.showJumpToLatest = true;
      callbacks.notifyListeners();
    }

    if (!runtime.scrollController.following) {
      markUnread();
      return;
    }
    runtime.scrollController.followAfterLayout();
  }

  List<String> internalSplitSegments(String text) {
    if (hasMarkdownBlock(text)) return [text];
    final value = text.trim();
    if (value.isEmpty) return const ['……'];
    // Keep a markup tree intact across newlines in live, poll and replay paths.
    if (hasDisplayMarkup(value)) return [value];
    final parts = value
        .split(RegExp(r'\r?\n+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return parts.isEmpty ? const ['……'] : parts;
  }
}
