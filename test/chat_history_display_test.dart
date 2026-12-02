import 'package:flutter_test/flutter_test.dart';
import 'package:presencekit_mobile/models/chat_history_display.dart';
import 'package:presencekit_mobile/models/app_models.dart';

void main() {
  test('58: only uncorrelated empty legacy writer blocks are retired', () {
    final orphan = {
      'time': '03:44',
      'user': 'draft\n> speaker:user turn_id:old',
      'assistant': '',
    };
    expect(ChatLogEntry.fromJson(orphan).legacyUserOnly, isTrue);
    for (final extra in <Map<String, dynamic>>[
      {'assistant': 'reply'},
      {'request_id': 'request'},
      {'turn_id': 'turn'},
      {
        'media_refs': [
          {'filename': 'image.png'},
        ],
      },
      {'user': 'quote\n> speaker:user\nmore'},
      {'user': 'plain user-only'},
      {'user': 'quote\n> speaker:user\n> speaker:assistant'},
    ]) {
      expect(
        ChatLogEntry.fromJson({...orphan, ...extra}).legacyUserOnly,
        isFalse,
        reason: extra.toString(),
      );
    }
  });

  test(
    '57: terminal footer whitespace and compact quote variants stay hidden',
    () {
      for (final footer in [
        '\n> speaker:user turn_id:fixture-turn\n\n',
        '\r\n>speaker:user turn_id:fixture-turn  \r\n',
        '\n> speaker:user turn_id:fixture-turn\t\n',
      ]) {
        expect(historyVisibleText('original$footer'), 'original');
      }
      expect(historyVisibleText('>speaker:user turn_id:fixture-turn\n'), '');
      expect(
        historyVisibleText('ordinary >speaker:user example'),
        'ordinary >speaker:user example',
      );
    },
  );
  test('history JSON hides writer footer and retains canonical identity', () {
    final entry = ChatLogEntry.fromJson({
      'time': '12:00',
      'turn_id': 'canonical',
      'user': 'question\n> speaker:user turn_id:user-turn',
      'assistant': 'answer\n> speaker:assistant turn_id:canonical',
      'assistant_display_text':
          'display\n> speaker:assistant turn_id:canonical',
    });
    expect(entry.user, 'question');
    expect(entry.assistant, 'answer');
    expect(entry.assistantDisplayText, 'display');
    expect(entry.turnId, 'canonical');
    expect(
      historyVisibleText(
        'voice\n> speaker:user source:mobile modality:voice asr_low:1',
      ),
      'voice',
    );
    expect(historyVisibleText('text\n> speaker:user'), 'text');
  });
  test('terminal writer footer is hidden without dropping normal quotes', () {
    expect(
      historyVisibleText(
        '我觉得你好像有点不一样了\n> speaker:user turn_id:fixture-user-turn',
      ),
      '我觉得你好像有点不一样了',
    );
    expect(
      historyVisibleText('body\n> speaker:user turn_id:inside\nmore'),
      'body\n> speaker:user turn_id:inside\nmore',
    );
  });
  test(
    'current exact and unverified reply envelopes recover multiline quotes',
    () {
      for (final metadata in [
        '作者=角色，时间=2026-10-10T12:00:00+08:00，message_id=turn:assistant',
        '作者=用户，时间=2026-10-10T12:00:00+08:00，message_id=turn:user',
        '旧引用无稳定锚点，作者未经核验，客户端时间=2026-10-10T12:00:00+08:00',
      ]) {
        final display = historyUserDisplay(
          '用户引用回复：$metadata，原文「first\n<b>second</b>」：my\n\nreply',
        );
        expect(display.quote, 'first\n<b>second</b>');
        expect(display.text, 'my\n\nreply');
      }
    },
  );
  group('reply_to sidecar (reply-context boundary, step 1)', () {
    test('entry parses the structured sidecar', () {
      final entry = ChatLogEntry.fromJson({
        'time': '12:00',
        'user': 'my reply',
        'assistant': 'answer',
        'reply_to': {
          'text': 'the quoted bit',
          'ts': 1791523200,
          'message_id': 'turn-1:assistant',
          'author': 'assistant',
          'verification_status': 'verified',
        },
      });
      expect(entry.user, 'my reply');
      final sidecar = entry.replyTo;
      expect(sidecar, isNotNull);
      expect(sidecar!.text, 'the quoted bit');
      expect(sidecar.messageId, 'turn-1:assistant');
      expect(sidecar.author, 'assistant');
      expect(sidecar.verificationStatus, 'verified');
      expect(
        sidecar.timestamp,
        DateTime.fromMillisecondsSinceEpoch(1791523200000),
      );
    });

    test('verified sidecar supplies the quote; body is used verbatim', () {
      final sidecar = HistoryReplyTo.tryParse({
        'text': 'quoted fragment',
        'verification_status': 'verified',
      });
      // Even a body that merely looks like an envelope is left untouched:
      // with a sidecar the regex recovery must not run at all.
      const body = '用户引用的消息锚点不可核验（可能已裁剪或不属于当前对话），请勿猜测作者、时间或上下文：discuss';
      final display = historyUserDisplayResolved(body, sidecar);
      expect(display.text, body);
      expect(display.quote, 'quoted fragment');
    });

    test('unverified sidecar still renders the client-provided fragment', () {
      final sidecar = HistoryReplyTo.tryParse({
        'text': 'old fragment',
        'verification_status': 'unverified',
      });
      final display = historyUserDisplayResolved('my reply', sidecar);
      expect(display, (text: 'my reply', quote: 'old fragment'));
    });

    test('unavailable sidecar hangs no quote card; body stays clean', () {
      final entry = ChatLogEntry.fromJson({
        'time': '12:00',
        'user': 'my reply',
        'assistant': '',
        'reply_to': {'text': '', 'verification_status': 'unavailable'},
      });
      expect(entry.replyTo, isNotNull);
      expect(entry.replyTo!.isUnavailable, isTrue);
      final display = historyUserDisplayResolved(entry.user, entry.replyTo);
      expect(display, (text: 'my reply', quote: null));
    });

    test('missing or malformed sidecar falls back to envelope recovery', () {
      expect(HistoryReplyTo.tryParse(null), isNull);
      expect(HistoryReplyTo.tryParse('junk'), isNull);
      expect(HistoryReplyTo.tryParse(const <String, dynamic>{}), isNull);
      final entry = ChatLogEntry.fromJson({
        'time': '12:00',
        'user': '用户回复了你今天 12:00发送的这条消息「hello」：yes',
        'assistant': '',
        'reply_to': 'not-a-map',
      });
      expect(entry.replyTo, isNull);
      final display = historyUserDisplayResolved(entry.user, entry.replyTo);
      expect(display, (text: 'yes', quote: 'hello'));
    });
  });
  test('legacy envelope recovers without interpreting ordinary quotes', () {
    expect(historyUserDisplay('用户回复了你今天 12:00发送的这条消息「hello」：yes'), (
      text: 'yes',
      quote: 'hello',
    ));
    for (final text in [
      'first\n\nsecond',
      '原文「quoted」：body',
      '用户引用回复：not a server envelope，原文「hello」：body',
    ]) {
      expect(historyUserDisplay(text), (text: text, quote: null));
    }
  });
}
