import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:presencekit_mobile/l10n/l10n.dart';
import 'package:presencekit_mobile/models/app_models.dart';
import 'package:presencekit_mobile/models/tool_activity.dart';
import 'package:presencekit_mobile/widgets/tool_activity_widgets.dart';

void main() {
  test(
    'receipt parsing rejects unrelated realms and preserves unknown outcomes',
    () {
      final json = {
        'source': 'reality',
        'event_id': 'e1',
        'chain_id': 'c1',
        'char_id': 'ch',
        'tool_name': 'read_document',
        'status': 'unknown',
      };
      final activity = ToolActivity.tryParse(json)!;
      expect(activity.status, 'unknown');
      expect(
        activity.sameChain(ToolActivity.tryParse({...json, 'event_id': 'e2'})),
        isTrue,
      );
      expect(
        activity.sameChain(
          ToolActivity.tryParse({...json, 'char_id': 'other'}),
        ),
        isFalse,
      );
      expect(ToolActivity.tryParse({...json, 'source': 'dream'}), isNull);
      expect(ToolActivity.tryParse({'tool_name': 'incomplete'}), isNull);
      final entry = ChatLogEntry.fromJson({'tool_activity': json});
      expect(entry.toolActivity!.eventId, 'e1');
      expect(entry.assistant, isEmpty);
      expect(const YxPrefs().showToolActivity, isTrue);
    },
  );

  test('grouped activity exposes turn, request and seq for ordering', () {
    final json = {
      'source': 'reality',
      'event_id': 'e9',
      'chain_id': 'c9',
      'char_id': 'ch',
      'tool_name': 'read_document',
      'status': 'success',
      'turn_id': 'turn_9',
      'request_id': 'req_9',
      'seq': 3,
    };
    final activity = ToolActivity.tryParse(json)!;
    expect(activity.turnId, 'turn_9');
    expect(activity.requestId, 'req_9');
    expect(activity.seq, 3);
    // A standalone activity row carries its correlator only inside the
    // activity payload; the entry must hoist it for turn grouping.
    final entry = ChatLogEntry.fromJson({'tool_activity': json});
    expect(entry.turnId, 'turn_9');
    expect(entry.requestId, 'req_9');
    // Top-level identity wins over the activity payload when both exist.
    final turnEntry = ChatLogEntry.fromJson({
      'turn_id': 'turn_top',
      'request_id': 'req_top',
      'tool_activity': json,
    });
    expect(turnEntry.turnId, 'turn_top');
    expect(turnEntry.requestId, 'req_top');
    // Ungrouped activities stay ungrouped.
    final bare = ChatLogEntry.fromJson({
      'tool_activity': {
        'source': 'reality',
        'event_id': 'e11',
        'chain_id': 'c11',
        'char_id': 'ch',
        'tool_name': 'read_document',
        'status': 'success',
      },
    });
    expect(bare.turnId, isNull);
    expect(bare.toolActivity!.seq, isNull);
  });

  test('activity summary parses from summary, falls back to purpose, '
      'then to the raw tool name', () {
    Map<String, Object> json(Map<String, Object> extra) => {
      'source': 'reality',
      'event_id': 'e1',
      'chain_id': 'c1',
      'char_id': 'ch',
      'tool_name': 'read_document',
      'status': 'success',
      ...extra,
    };
    final withSummary = ToolActivity.tryParse(
      json({'summary': '整理今晚的安排'}),
    )!;
    expect(withSummary.summary, '整理今晚的安排');
    expect(withSummary.displayLabel, '整理今晚的安排');
    // summary wins over purpose when both are present.
    final both = ToolActivity.tryParse(
      json({'summary': '  汇总句  ', 'purpose': '目的句'}),
    )!;
    expect(both.summary, '汇总句');
    // purpose alone is honoured.
    final purposeOnly = ToolActivity.tryParse(json({'purpose': '目的句'}))!;
    expect(purposeOnly.summary, '目的句');
    expect(purposeOnly.displayLabel, '目的句');
    // Blank or absent summary leaves the raw tool name as the label.
    final blank = ToolActivity.tryParse(json({'summary': '   '}))!;
    expect(blank.summary, isNull);
    expect(blank.displayLabel, 'read_document');
    final absent = ToolActivity.tryParse(json({}))!;
    expect(absent.summary, isNull);
    expect(absent.displayLabel, 'read_document');
  });

  test('sameGroup groups by turn first, then chain, never standalone', () {
    ToolActivity activity({
      required String eventId,
      String? turnId,
      String chainId = '',
      String characterId = 'ch',
    }) => ToolActivity(
      eventId: eventId,
      chainId: chainId,
      characterId: characterId,
      name: 'tool',
      status: 'success',
      turnId: turnId,
    );
    final a = activity(eventId: 'e1', turnId: 't1', chainId: 'c1');
    // Same turn wins even across different chains.
    expect(
      a.sameGroup(activity(eventId: 'e2', turnId: 't1', chainId: 'c2')),
      isTrue,
    );
    // Different turns of one chain stay separate bars.
    expect(
      a.sameGroup(activity(eventId: 'e3', turnId: 't2', chainId: 'c1')),
      isFalse,
    );
    // Without turns, the chain groups.
    final chained = activity(eventId: 'e4', chainId: 'c9');
    expect(
      chained.sameGroup(activity(eventId: 'e5', chainId: 'c9')),
      isTrue,
    );
    expect(
      chained.sameGroup(activity(eventId: 'e6', chainId: 'c8')),
      isFalse,
    );
    // A different character never groups.
    expect(
      a.sameGroup(
        activity(eventId: 'e7', turnId: 't1', characterId: 'other'),
      ),
      isFalse,
    );
    // Standalone activities (no turn, no chain) never group.
    final solo = activity(eventId: 'e8');
    expect(solo.sameGroup(activity(eventId: 'e9')), isFalse);
    expect(solo.sameGroup(null), isFalse);
  });

  testWidgets(
    'compact status rows show right-hand dots and joined chains in both themes',
    (tester) async {
      for (final palette in [YxPalette.light, YxPalette.dark]) {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Column(
                children: [
                  for (final status in ['success', 'error', 'unknown'])
                    ToolActivityRow(
                      c: palette,
                      activity: ToolActivity(
                        eventId: status,
                        chainId: 'c',
                        characterId: 'ch',
                        name: status,
                        status: status,
                      ),
                      connectBefore: status != 'success',
                      connectAfter: status != 'unknown',
                    ),
                ],
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(tester.widget<Text>(find.text('success')).style!.fontSize, 9.5);
        final circles = find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).shape == BoxShape.circle,
        );
        expect(circles, findsNWidgets(3));
        expect(
          tester.getCenter(circles.first).dx,
          greaterThan(tester.getTopRight(find.text('success')).dx),
        );
        final colors = tester
            .widgetList<Container>(circles)
            .map((w) => (w.decoration as BoxDecoration).color)
            .toList();
        expect(colors, [
          const Color(0xFF4C9B70),
          const Color(0xFFD36B6B),
          palette.ink3,
        ]);
        expect(tester.getSize(find.byType(ToolActivityRow).first).height, 22);
      }
    },
  );
}
