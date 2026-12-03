import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _nativeSources({bool activity = false}) {
  const root = 'android/app/src/main/kotlin/com/presencekit/mobile/';
  final names = activity ? ['MainActivity.kt', 'NativeActivityRuntime.kt', 'NativeDevicePermissions.kt', 'ConnectionSettingsMethods.kt', 'ProfileSettingsMethods.kt', 'CapabilitySettingsMethods.kt', 'AppearanceSettingsMethods.kt'] : ['MobileNotificationService.kt', 'MobileRelayConsumer.kt', 'MobileBackgroundPolling.kt', 'MobileBackgroundTransport.kt', 'MobileNotificationPresenter.kt'];
  return names.map((name) => File('$root$name').readAsStringSync()).join('\n');
}

void main() {
  test('background service status queries the live service lifecycle flag', () {
    final activitySource = _nativeSources(activity: true);
    final serviceSource = _nativeSources();

    expect(
      activitySource,
      contains('result.success(MobileNotificationService.isServiceRunning)'),
    );
    expect(
      activitySource,
      isNot(
        contains(
          'result.success(prefs.getBoolean('
          '"backgroundNotificationServiceRunning"',
        ),
      ),
    );
    expect(serviceSource, contains('var isServiceRunning: Boolean = false'));
    expect(serviceSource, contains('isServiceRunning = true'));
    expect(serviceSource, contains('isServiceRunning = false'));
  });

  final serviceSource = _nativeSources();

  test('relay event routes to poll instead of direct delivery', () {
    final signal = jsonEncode({
      'id': 'signal-contract-1',
      'seq': 42,
      'user_id': '10001',
      'timestamp': 1781280000,
      'signal': 'new_message',
    });
    final event = jsonEncode({'event': 'message', 'message': signal});
    final decoded =
        jsonDecode(
              (jsonDecode(event) as Map<String, dynamic>)['message'] as String,
            )
            as Map<String, dynamic>;

    expect(decoded, contains('signal'));
    expect(decoded, isNot(contains('content')));
    expect(serviceSource, contains('triggerRelaySignalPoll(generation)'));
    expect(
      serviceSource,
      contains(
        'pollOnce(allowRelayFallback = true, allowRelayConnected = true)',
      ),
    );
  });

  test(
    'legacy relay content is ignored and still forces authenticated poll',
    () {
      final legacy = jsonEncode({
        'id': 'legacy-contract-1',
        'content': '旧式正文',
        'user_id': '10001',
        'timestamp': 1781280000,
      });
      final event = jsonEncode({'event': 'message', 'message': legacy});
      final decoded =
          jsonDecode(
                (jsonDecode(event) as Map<String, dynamic>)['message']
                    as String,
              )
              as Map<String, dynamic>;

      expect(decoded, contains('content'));
      expect(decoded, isNot(contains('signal')));
      expect(
        serviceSource,
        isNot(contains('consumeMobileMessage(item, "relay")')),
      );
      expect(
        serviceSource,
        contains('legacy payloads containing content must return to the'),
      );
    },
  );

  test('relay uses bounded fallback plus connected-socket safety polls', () {
    expect(
      serviceSource,
      contains('internal val relayFallbackThresholdMs = 60_000L'),
    );
    expect(
      serviceSource,
      contains('internal val supplementalPollIntervalMs = 15 * 60 * 1000L'),
    );
    expect(serviceSource, contains('runConnectedSafetyPoll()'));
    expect(
      serviceSource,
      contains('name = "companion-mobile-relay-safety-poll"'),
    );
  });

  test('notification open is marked for a Flutter catch-up', () {
    final activitySource = _nativeSources(activity: true);

    expect(serviceSource, contains('action = MobileNotificationService.openLatestMessageAction'));
    expect(
      activitySource,
      contains('MobileNotificationService.openLatestMessageAction'),
    );
    expect(activitySource, contains('"pendingOpenLatestMessage"'));
    expect(activitySource, contains('"consumePendingOpenLatestMessage"'));
    expect(activitySource, contains('MobileDeliveryChannel.dispatch(call, prefs, result)'));
    final channelSource = File(
      'android/app/src/main/kotlin/com/presencekit/mobile/MobileDeliveryChannel.kt',
    ).readAsStringSync();
    expect(channelSource, contains('"consumePendingMobileContents"'));
    expect(channelSource, contains('"consumePendingMobileEnvelopes"'));
    expect(channelSource, contains('store.mergeSeen(ids)'));
    expect(
      serviceSource,
      contains('store.acceptIncoming(item, origin, owner)'),
    );
    expect(serviceSource, isNot(contains('Intentional dual write')));
  });
}
