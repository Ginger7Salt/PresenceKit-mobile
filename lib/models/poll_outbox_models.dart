// Domain model split from app_models.dart (Phase 2). Class bodies are
// verbatim; only the private top-level helpers were renamed to internal
// names in model_helpers.dart so sibling model files can share them.

import 'chat_artifact.dart';
import 'chat_models.dart';
import 'model_helpers.dart';
import 'vault_models.dart';

class MobilePollMessage {
  const MobilePollMessage({
    required this.id,
    required this.seq,
    required this.content,
    this.displayText,
    required this.userId,
    required this.timestamp,
    required this.behaviorKind,
    required this.behaviorDelivery,
    required this.behaviorLevel,
    required this.behaviorId,
    this.charId,
    this.requestId,
    this.voiceAvailable = false,
    this.sticker,
    this.artifacts = const [],
    this.behavior = const {},
    this.credentialRequest,
  });

  factory MobilePollMessage.fromJson(Map<String, dynamic> json) {
    final rawTimestamp = json['timestamp'];
    final rawBehavior = json['behavior'];
    final behavior = rawBehavior is Map
        ? Map<String, dynamic>.from(rawBehavior)
        : const <String, dynamic>{};
    final rawChar = json['char_id']?.toString().trim();
    return MobilePollMessage(
      id: (json['id'] ?? '').toString(),
      seq: json['seq'] is num ? (json['seq'] as num).toInt() : null,
      content: (json['content'] ?? '').toString(),
      displayText: json['display_text'] is String
          ? json['display_text'] as String
          : null,
      userId: (json['user_id'] ?? '').toString(),
      timestamp: rawTimestamp is num
          ? DateTime.fromMillisecondsSinceEpoch((rawTimestamp * 1000).round())
          : null,
      behaviorKind: (behavior['kind'] ?? '').toString(),
      behaviorDelivery: (behavior['delivery'] ?? '').toString(),
      behaviorLevel: (behavior['level'] ?? '').toString(),
      behaviorId: (behavior['behavior_id'] ?? '').toString(),
      charId: (rawChar == null || rawChar.isEmpty) ? null : rawChar,
      requestId:
          json['request_id'] is String &&
              (json['request_id'] as String).isNotEmpty
          ? json['request_id'] as String
          : null,
      voiceAvailable: json['voice_available'] == true,
      sticker: StickerPayload.fromJson(json['sticker']),
      artifacts: ChatArtifact.parseList(json['artifacts']),
      behavior: behavior,
      credentialRequest:
          json['type'] == 'credential_request' && json['credential_request'] is Map
          ? CredentialRequest.fromJson(
              Map<String, dynamic>.from(json['credential_request'] as Map),
            )
          : null,
    );
  }

  final String id;
  final int? seq;
  final String content;
  final String? displayText;
  final String userId;
  final DateTime? timestamp;
  final String behaviorKind;
  final String behaviorDelivery;
  final String behaviorLevel;
  final String behaviorId;
  final String? charId;
  final String? requestId;
  final bool voiceAvailable;
  final StickerPayload? sticker;
  final List<ChatArtifact> artifacts;
  final Map<String, dynamic> behavior;

  /// Non-message queue event: a vault fill-in request (PR-4). Such items
  /// carry no chat content and must be routed to the vault, never rendered
  /// as a chat bubble.
  final CredentialRequest? credentialRequest;

  bool get isCredentialRequestEvent => credentialRequest != null;

  Map<String, dynamic> toQueueItemJson() => {
    'id': id,
    'turn_id': id,
    if (requestId != null) 'request_id': requestId,
    if (seq != null) 'seq': seq,
    'content': content,
    if (displayText != null) 'display_text': displayText,
    'user_id': userId,
    if (timestamp != null)
      'timestamp': timestamp!.millisecondsSinceEpoch / 1000.0,
    if (charId != null) 'char_id': charId,
    if (behavior.isNotEmpty)
      'behavior': behavior
    else if (behaviorKind.isNotEmpty ||
        behaviorDelivery.isNotEmpty ||
        behaviorLevel.isNotEmpty ||
        behaviorId.isNotEmpty)
      'behavior': {
        'kind': behaviorKind,
        'delivery': behaviorDelivery,
        'level': behaviorLevel,
        'behavior_id': behaviorId,
      },
    if (voiceAvailable) 'voice_available': true,
    if (sticker != null) 'sticker': sticker!.toJson(),
    if (artifacts.isNotEmpty)
      'artifacts': [for (final a in artifacts) a.toJson()],
    if (credentialRequest != null) ...{
      'type': 'credential_request',
      'credential_request': {
        'credential_request_id': credentialRequest!.credentialRequestId,
        'label': credentialRequest!.label,
        'kind': credentialRequest!.kind,
        'site_name': credentialRequest!.siteName,
        'url': credentialRequest!.url,
        'username': credentialRequest!.username,
        'notes': credentialRequest!.notes,
        'sandbox_task_id': credentialRequest!.sandboxTaskId,
        'status': credentialRequest!.status,
        if (credentialRequest!.expiresAt != null)
          'expires_at':
              credentialRequest!.expiresAt!.millisecondsSinceEpoch / 1000.0,
      },
    },
  };

  ChatMessage toChatMessage() {
    return ChatMessage(
      role: 'him',
      text: content,
      displayText: displayText,
      dateKey: timestamp == null ? null : modelChatDateKey(timestamp!),
      time: timestamp == null ? '刚才' : modelFormatDateTime(timestamp!),
      sticker: sticker,
      turnId: id.trim().isEmpty ? null : id.trim(),
    );
  }
}

class PendingMobileEnvelope {
  const PendingMobileEnvelope({
    required this.content,
    this.id,
    this.seq,
    this.timestamp,
    this.turnId,
    this.requestId,
    this.origin,
    this.owner,
    this.charId,
    this.displayText,
    this.replayable = false,
    this.artifacts = const [],
    this.sticker,
    this.behavior = const {},
    this.voiceAvailable = false,
  });

  factory PendingMobileEnvelope.fromJson(Map<String, dynamic> json) {
    final rawTimestamp = json['timestamp'];
    return PendingMobileEnvelope(
      content: (json['content'] ?? '').toString(),
      id: _optionalId(json['id']),
      seq: json['seq'] is num ? (json['seq'] as num).toInt() : null,
      timestamp: rawTimestamp is num
          ? DateTime.fromMillisecondsSinceEpoch((rawTimestamp * 1000).round())
          : null,
      turnId: _optionalId(json['turn_id']) ?? _optionalId(json['id']),
      requestId: _optionalId(json['request_id']),
      origin: _optionalId(json['origin']),
      owner: _optionalId(json['owner']),
      charId: _optionalId(json['char_id']),
      displayText: json['display_text'] is String
          ? json['display_text'] as String
          : null,
      replayable: json['replayable'] == true,
      artifacts: ChatArtifact.parseList(json['artifacts']),
      sticker: StickerPayload.fromJson(json['sticker']),
      behavior: json['behavior'] is Map
          ? Map<String, dynamic>.from(json['behavior'] as Map)
          : const {},
      voiceAvailable: json['voice_available'] == true,
    );
  }

  static String? _optionalId(Object? value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  final String content;
  final String? id;
  final int? seq;
  final DateTime? timestamp;
  final String? turnId;
  final String? requestId;
  final String? origin;
  final String? owner;
  final String? charId;
  final String? displayText;
  final bool replayable;
  final List<ChatArtifact> artifacts;
  final StickerPayload? sticker;
  final Map<String, dynamic> behavior;
  final bool voiceAvailable;

  String? get identity => turnId ?? id;

  ChatMessage? toArtifactMessage() {
    if (artifacts.isEmpty) return null;
    return ChatMessage(
      role: 'him',
      text: '',
      dateKey: timestamp == null ? null : modelChatDateKey(timestamp!),
      time: timestamp == null ? '刚刚' : modelFormatDateTime(timestamp!),
      timestamp: timestamp,
      turnId: identity,
      artifacts: artifacts,
      retainOnRefresh: true,
    );
  }

  ChatMessage toChatMessage() {
    return ChatMessage(
      role: 'him',
      text: content,
      displayText: displayText,
      dateKey: timestamp == null ? null : modelChatDateKey(timestamp!),
      time: timestamp == null ? '刚刚' : modelFormatDateTime(timestamp!),
      timestamp: timestamp,
      turnId: identity,
      retainOnRefresh: true,
    );
  }
}

class MobileActivationResult {
  const MobileActivationResult({
    required this.ok,
    required this.active,
    this.error,
  });

  factory MobileActivationResult.fromJson(Map<String, dynamic> json) {
    final error = json['error']?.toString().trim();
    return MobileActivationResult(
      ok: json['ok'] == true,
      active: json['active'] == true,
      error: error == null || error.isEmpty ? null : error,
    );
  }

  final bool ok;
  final bool active;
  final String? error;
}

class MobilePollResult {
  const MobilePollResult({
    required this.ok,
    required this.active,
    required this.messages,
    this.cursor,
    this.error,
  });

  factory MobilePollResult.fromJson(Map<String, dynamic> json) {
    final rawMessages = json['messages'];
    final error = json['error']?.toString().trim();
    return MobilePollResult(
      ok: json['ok'] == true,
      active: json['active'] == true,
      messages: rawMessages is List
          ? rawMessages
                .whereType<Map>()
                .map(
                  (message) => MobilePollMessage.fromJson(
                    Map<String, dynamic>.from(message),
                  ),
                )
                .where(
                  (message) =>
                      message.content.trim().isNotEmpty ||
                      message.sticker != null ||
                      message.isCredentialRequestEvent,
                )
                .toList(growable: false)
          : const [],
      cursor: json['cursor'] is num ? (json['cursor'] as num).toInt() : null,
      error: error == null || error.isEmpty ? null : error,
    );
  }

  final bool ok;
  final bool active;
  final List<MobilePollMessage> messages;
  final int? cursor;
  final String? error;
}
