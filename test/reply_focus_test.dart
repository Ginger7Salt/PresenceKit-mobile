import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:presencekit_mobile/l10n/l10n.dart';
import 'package:presencekit_mobile/widgets/chat_widgets.dart';
import 'package:presencekit_mobile/models/app_models.dart';
import 'package:presencekit_mobile/models/chat_history_display.dart';
import 'package:presencekit_mobile/services/mobile_outbox_store.dart';

void main() {
  testWidgets('long pressing the third bubble selects that bubble', (
    tester,
  ) async {
    final messages = ['same', 'middle', 'same']
        .map(
          (text) => ChatMessage(
            role: 'him',
            text: text,
            time: '12:00',
            turnId: 'original',
          ),
        )
        .toList();
    ReplyTarget? selected;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Column(
            children: [
              for (final message in messages)
                HimMessage(
                  c: YxPalette.light,
                  time: message.time,
                  prefs: const YxPrefs(),
                  text: message.text,
                  onReply: () => selected = ReplyTarget.fromMessage(
                    message,
                    messages: messages,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.longPress(find.text('same').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reply'));
    await tester.pumpAndSettle();
    expect(selected!.toJson()['segment_index'], 2);
    expect(selected!.toJson()['focus_text'], 'same');
  });
  test(
    'a repeated third bubble keeps its turn anchor through outbox restore',
    () {
      final messages = ['same', 'middle', 'same']
          .asMap()
          .entries
          .map(
            (part) => ChatMessage(
              role: 'him',
              text: part.value,
              time: '12:00',
              turnId: 'original',
              timestamp: DateTime.fromMillisecondsSinceEpoch(1000 + part.key),
            ),
          )
          .toList();
      final quote = ReplyTarget.fromMessage(messages[2], messages: messages);
      expect(quote.toJson(), {
        'text': 'same',
        'ts': 1.0,
        'message_id': 'original:assistant',
        'focus_text': 'same',
        'segment_index': 2,
      });
      final row = OutboxEntry(
        requestId: 'request',
        scope: 'scope',
        sequence: 1,
        createdAt: DateTime.utc(2026),
        text: 'reply',
        replyTo: quote,
      );
      final restored = OutboxEntry.fromJson(row.toJson());
      expect(restored.replyTo!.toJson(), quote.toJson());
      expect(
        restored.toJson()['payload_digest'],
        row.toJson()['payload_digest'],
      );
    },
  );

  test(
    'history prefers focused bubble and old reply payloads stay compatible',
    () {
      final sidecar = HistoryReplyTo.tryParse({
        'text': 'whole preview',
        'focus_text': 'second bubble',
        'segment_index': 1,
        'verification_status': 'verified',
      });
      expect(sidecar!.displayQuote, 'second bubble');
      final old = ReplyTarget(
        text: 'legacy',
        timestamp: DateTime.fromMillisecondsSinceEpoch(1000),
      );
      expect(old.toJson(), {'text': 'legacy', 'ts': 1.0});
    },
  );
}
