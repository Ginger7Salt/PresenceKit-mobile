import 'package:flutter/services.dart';

import '../../models/app_models.dart';
import '../../models/background_status.dart';
import '../../models/battery_status.dart';
import '../../models/screen_context.dart';
import '../platform_settings_channel.dart';

/// Settings group mixed into `AppSettingsStore` (Phase 2 split of
/// app_settings_store.dart). Method bodies are verbatim; the only edit
/// is `_channelAvailable` -> the internal [channelAvailableInternal]
/// getter declared here and provided by the store core, because Dart
/// privates cannot cross libraries.
mixin ConnectionSettings {
  bool get channelAvailableInternal;

  Future<String?> loadChatOutbox() async {
    if (!channelAvailableInternal) return null;
    return PlatformSettingsChannel.channel.invokeMethod<String>('loadChatOutbox');
  }

  Future<void> saveChatOutbox(String value) async {
    if (!channelAvailableInternal) return;
    await PlatformSettingsChannel.channel.invokeMethod<void>(
      'saveChatOutbox', {'value': value},
    );
  }

  Future<String?> loadAppLanguage() async {
    if (!channelAvailableInternal) return null;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<String>(
        'getAppLanguage',
      );
    } on PlatformException {
      return null;
    }
  }

  Future<void> saveAppLanguage(String value) async {
    if (!channelAvailableInternal) return;
    try {
      await PlatformSettingsChannel.channel.invokeMethod<void>(
        'setAppLanguage',
        {'value': value},
      );
    } on PlatformException {
      // Language changes remain effective for this session if persistence fails.
    }
  }

  Future<String?> loadBackendBaseUrl() async {
    if (!channelAvailableInternal) return null;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<String>(
        'getBackendBaseUrl',
      );
    } on PlatformException {
      return null;
    }
  }

  Future<void> saveBackendBaseUrl(String value) async {
    if (!channelAvailableInternal) return;
    await PlatformSettingsChannel.channel.invokeMethod<void>(
      'setBackendBaseUrl',
      {'value': value},
    );
  }

  Future<String?> loadAdminToken() async {
    if (!channelAvailableInternal) return null;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<String>(
        'getAdminToken',
      );
    } on PlatformException {
      return null;
    }
  }

  Future<void> saveAdminToken(String value) async {
    if (!channelAvailableInternal) return;
    await PlatformSettingsChannel.channel.invokeMethod<void>('setAdminToken', {
      'value': value,
    });
  }

  Future<String?> loadOwnerUserId() async {
    if (!channelAvailableInternal) return null;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<String>(
        'getOwnerUserId',
      );
    } on PlatformException {
      return null;
    }
  }

  Future<void> saveOwnerUserId(String value) async {
    if (!channelAvailableInternal) return;
    await PlatformSettingsChannel.channel.invokeMethod<void>('setOwnerUserId', {
      'value': value,
    });
  }

  Future<Set<String>> loadTrustedCleartextOrigins() async {
    if (!channelAvailableInternal) return const {};
    try {
      final values = await PlatformSettingsChannel.channel
          .invokeMethod<List<dynamic>>('getTrustedCleartextOrigins');
      return values?.map((v) => v.toString()).toSet() ?? const {};
    } on PlatformException {
      return const {};
    }
  }

  Future<bool> addTrustedCleartextOrigin(String value) async {
    if (!channelAvailableInternal) return false;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<bool>(
            'addTrustedCleartextOrigin',
            {'value': value},
          ) ??
          false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> isAllowedBaseUrl(String raw) async {
    if (!channelAvailableInternal) return false;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<bool>(
            'isAllowedBaseUrl',
            {'value': raw},
          ) ??
          false;
    } on PlatformException {
      return false;
    }
  }

  Future<String?> normalizeOrigin(String raw) async {
    if (!channelAvailableInternal) return null;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<String?>(
        'normalizeOrigin',
        {'value': raw},
      );
    } on PlatformException {
      return null;
    }
  }

  Future<bool> isConfirmablePrivateCleartextOrigin(String origin) async {
    if (!channelAvailableInternal) return false;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<bool>(
            'isConfirmablePrivateCleartextOrigin',
            {'value': origin},
          ) ??
          false;
    } on PlatformException {
      return false;
    }
  }

  /// Local Reality session character for [origin]+[owner]. Independent of
  /// server `active_character`; does not authorize chat scope by itself.
  Future<String?> loadSessionCharacterId({
    String? origin,
    String? owner,
  }) async {
    if (!channelAvailableInternal) return null;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<String>(
        'getSessionCharacterId',
        {'origin': origin, 'owner': owner},
      );
    } on PlatformException {
      return null;
    }
  }

  Future<void> saveSessionCharacterId(
    String? characterId, {
    String? origin,
    String? owner,
  }) async {
    if (!channelAvailableInternal) return;
    try {
      await PlatformSettingsChannel.channel.invokeMethod<void>(
        'setSessionCharacterId',
        {'characterId': characterId, 'origin': origin, 'owner': owner},
      );
    } on PlatformException {
      // Session preference stays in memory if persistence fails.
    }
  }

  Future<String?> loadRelayBaseUrl() async {
    if (!channelAvailableInternal) return null;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<String>(
        'getRelayBaseUrl',
      );
    } on PlatformException {
      return null;
    }
  }

  Future<void> saveRelayBaseUrl(String value) async {
    if (!channelAvailableInternal) return;
    await PlatformSettingsChannel.channel.invokeMethod<void>(
      'setRelayBaseUrl',
      {'value': value},
    );
  }

  Future<String?> loadRelayToken() async {
    if (!channelAvailableInternal) return null;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<String>(
        'getRelayToken',
      );
    } on PlatformException {
      return null;
    }
  }

  Future<void> saveRelayToken(String value) async {
    if (!channelAvailableInternal) return;
    await PlatformSettingsChannel.channel.invokeMethod<void>('setRelayToken', {
      'value': value,
    });
  }

  Future<String?> loadRelayTopic() async {
    if (!channelAvailableInternal) return null;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<String>(
        'getRelayTopic',
      );
    } on PlatformException {
      return null;
    }
  }

  Future<void> saveRelayTopic(String value) async {
    if (!channelAvailableInternal) return;
    await PlatformSettingsChannel.channel.invokeMethod<void>('setRelayTopic', {
      'value': value,
    });
  }
}
