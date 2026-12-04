/// Structured `reply_to` sidecar projected by the backend on /chat-log
/// entries (reply-context boundary, step 1). The backend owns anchor
/// verification and strips legacy envelopes from the projected body; the
/// client only renders what the sidecar carries and never re-derives
/// authorship or context from body text.
class HistoryReplyTo {
  const HistoryReplyTo({
    required this.text,
    this.timestamp,
    this.messageId,
    this.focusText,
    this.segmentIndex,
    this.author,
    required this.verificationStatus,
  });

  /// Lenient parse: anything that is not a map carrying at least one known
  /// key is treated as "no sidecar", so older or malformed payloads fall
  /// back to the regex recovery in [historyUserDisplay].
  static HistoryReplyTo? tryParse(Object? raw) {
    if (raw is! Map) return null;
    const knownKeys = {
      'text',
      'ts',
      'message_id',
      'focus_text',
      'segment_index',
      'author',
      'verification_status',
    };
    if (!raw.keys.any(knownKeys.contains)) return null;
    final ts = raw['ts'];
    return HistoryReplyTo(
      text: (raw['text'] ?? '').toString(),
      timestamp: ts is num
          ? DateTime.fromMillisecondsSinceEpoch((ts * 1000).round())
          : null,
      messageId: raw['message_id']?.toString(),
      focusText: raw['focus_text'] is String
          ? raw['focus_text'] as String
          : null,
      segmentIndex:
          raw['segment_index'] is int && (raw['segment_index'] as int) >= 0
          ? raw['segment_index'] as int
          : null,
      author: raw['author']?.toString(),
      verificationStatus: (raw['verification_status'] ?? 'unverified')
          .toString(),
    );
  }

  /// The quoted fragment as restored by the backend (empty when the
  /// anchor could not be expanded).
  final String text;

  final DateTime? timestamp;
  final String? messageId;
  final String? focusText;
  final int? segmentIndex;

  /// Backend-declared author: 'user' or 'assistant'. Display does not
  /// branch on it; it is carried for parity with the wire contract.
  final String? author;

  /// 'verified' | 'unverified' | 'unavailable'.
  final String verificationStatus;

  bool get isUnavailable => verificationStatus == 'unavailable';

  /// Quote text safe to render on a quote card. An unavailable anchor has
  /// no trustworthy fragment, so nothing is quoted: the bubble renders as
  /// a plain message rather than hanging a placeholder card, keeping the
  /// projected clean body the only thing on screen.
  String? get displayQuote {
    final quote = focusText?.trim().isNotEmpty == true ? focusText! : text;
    return isUnavailable || quote.isEmpty ? null : quote;
  }
}

/// Resolve the visible body and quote for a history user row.
///
/// When the backend projected a [HistoryReplyTo] sidecar, the body is
/// already clean text: use it verbatim and take the quote from the
/// sidecar — the envelope regex never runs, so future backend variants
/// cannot leak guard text into the bubble. Without a sidecar, fall back
/// to the legacy regex recovery in [historyUserDisplay] for payloads
/// that predate the sidecar.
({String text, String? quote}) historyUserDisplayResolved(
  String raw,
  HistoryReplyTo? sidecar,
) {
  if (sidecar == null) return historyUserDisplay(raw);
  return (text: raw, quote: sidecar.displayQuote);
}

/// Recover display-only quotes from known, anchored server reply envelopes.
({String text, String? quote}) historyUserDisplay(String raw) {
  final current = RegExp(
    r'^用户引用回复：(作者=(?:用户|角色)，时间=[^，\n]+，message_id=[^，\n]+|旧引用无稳定锚点，作者未经核验，客户端时间=[^，\n]+)，原文「([\s\S]*?)」：',
  ).firstMatch(raw);
  if (current != null) {
    return (text: raw.substring(current.end), quote: current.group(2));
  }
  final legacy = RegExp(
    r'^用户回复了你(?:今天 \d{2}:\d{2}|\d+天前|\d+月\d+日)发送的这条消息「([\s\S]*?)」：',
  ).firstMatch(raw);
  if (legacy != null) {
    return (text: raw.substring(legacy.end), quote: legacy.group(1));
  }
  return (text: raw, quote: null);
}

/// Remove only a terminal legacy writer footer, never inline quoted text.
String historyVisibleText(String text) => text
    .trimRight()
    .replaceFirst(
      RegExp(
        r'(?:^|\r?\n)[ \t]*\\?>[ \t]*speaker:(?:user|assistant)(?:[ \t]+(?:turn_id|emotion|intensity|trigger|source|modality|asr_low):\S+)*[ \t]*$',
      ),
      '',
    )
    .trimRight();
