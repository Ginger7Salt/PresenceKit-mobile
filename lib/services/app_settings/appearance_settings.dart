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
mixin AppearanceSettings {
  bool get channelAvailableInternal;

  /// Save a generated raster image through Android's user-selected document URI.
  Future<bool> saveChatImage({
    required String filename,
    required String mime,
    required Uint8List bytes,
  }) async {
    if (!channelAvailableInternal ||
        bytes.isEmpty ||
        bytes.length > 25 * 1024 * 1024) {
      return false;
    }
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<bool>(
            'saveChatImage',
            {'name': filename, 'mime': mime.split(';').first, 'bytes': bytes},
          ) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<String?> loadCustomThemePalette() async {
    if (!channelAvailableInternal) return null;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<String>(
        'getCustomThemePalette',
      );
    } on PlatformException {
      return null;
    }
  }

  Future<void> saveCustomThemePalette(
    String value, {
    bool reportFailure = false,
  }) async {
    if (!channelAvailableInternal) return;
    try {
      await PlatformSettingsChannel.channel.invokeMethod<void>(
        'setCustomThemePalette',
        {'value': value},
      );
    } on PlatformException {
      if (reportFailure) rethrow;
    }
  }

  Future<void> deleteCustomThemePalette() async {
    if (!channelAvailableInternal) return;
    try {
      await PlatformSettingsChannel.channel.invokeMethod<void>(
        'deleteCustomThemePalette',
      );
    } on PlatformException {
      // Optional local theme; ignore failed delete attempts.
    }
  }

  Future<String?> loadProfileDisplayName({String? characterId}) async {
    if (!channelAvailableInternal) return null;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<String>(
        'getProfileDisplayName',
        {'characterId': characterId},
      );
    } on PlatformException {
      return null;
    }
  }

  Future<void> saveProfileDisplayName(
    String value, {
    String? characterId,
  }) async {
    if (!channelAvailableInternal) return;
    try {
      await PlatformSettingsChannel.channel.invokeMethod<void>(
        'setProfileDisplayName',
        {'value': value, 'characterId': characterId},
      );
    } on PlatformException {
      // Local display names are cosmetic; failing to persist is non-fatal.
    }
  }

  /// Caches the fully-resolved character display name (local nickname
  /// override, else backend character name, else the neutral fallback — see
  /// `resolveCharacterDisplayName()`) into native prefs so
  /// `MobileNotificationService` can use it as the background push
  /// notification title instead of the generic app name. Distinct from
  /// [saveProfileDisplayName], which only stores the raw local override.
  Future<void> cacheCharacterDisplayName(String value) async {
    if (!channelAvailableInternal) return;
    try {
      await PlatformSettingsChannel.channel.invokeMethod<void>(
        'cacheCharacterDisplayName',
        {'value': value},
      );
    } on PlatformException {
      // Best-effort cache for the background notification title; the
      // notification just falls back to the neutral label if this fails.
    }
  }

  Future<Uint8List?> pickProfileImage() async {
    if (!channelAvailableInternal) return null;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<Uint8List>(
        'pickProfileImage',
      );
    } on PlatformException {
      return null;
    }
  }

  Future<Uint8List?> pickChatBackgroundImage() async {
    if (!channelAvailableInternal) return null;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<Uint8List>(
        'pickChatBackgroundImage',
      );
    } on PlatformException {
      return null;
    }
  }

  Future<PickedUploadFile?> pickUploadFile() async {
    if (!channelAvailableInternal) return null;
    try {
      final raw = await PlatformSettingsChannel.channel
          .invokeMethod<Map<dynamic, dynamic>>('pickUploadFile');
      if (raw == null) return null;
      final bytes = raw['bytes'];
      if (bytes is! Uint8List || bytes.isEmpty) return null;
      final name = (raw['name'] ?? 'file').toString().trim();
      return PickedUploadFile(name: name.isEmpty ? 'file' : name, bytes: bytes);
    } on PlatformException {
      return null;
    }
  }

  /// W7：活动系统 · 阅读书库 — 选一个 PDF 文件。
  Future<PickedUploadFile?> pickPdfFile() async {
    if (!channelAvailableInternal) return null;
    try {
      final raw = await PlatformSettingsChannel.channel
          .invokeMethod<Map<dynamic, dynamic>>('pickPdfFile');
      if (raw == null) return null;
      final bytes = raw['bytes'];
      if (bytes is! Uint8List || bytes.isEmpty) return null;
      final name = (raw['name'] ?? 'book.pdf').toString().trim();
      return PickedUploadFile(
        name: name.isEmpty ? 'book.pdf' : name,
        bytes: bytes,
      );
    } on PlatformException {
      return null;
    }
  }

  Future<List<PickedUploadFile>> pickUploadImages() async {
    if (!channelAvailableInternal) return const [];
    try {
      final raw = await PlatformSettingsChannel.channel
          .invokeMethod<List<dynamic>>('pickUploadImages');
      if (raw == null) return const [];
      return raw
          .whereType<Map>()
          .map((item) => Map<dynamic, dynamic>.from(item))
          .map((item) {
            final bytes = item['bytes'];
            if (bytes is! Uint8List || bytes.isEmpty) return null;
            final name = (item['name'] ?? 'image').toString().trim();
            return PickedUploadFile(
              name: name.isEmpty ? 'image' : name,
              bytes: bytes,
            );
          })
          .nonNulls
          .toList(growable: false);
    } on PlatformException {
      return const [];
    }
  }

  Future<Uint8List?> loadProfileAvatar({String? characterId}) async {
    if (!channelAvailableInternal) return null;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<Uint8List>(
        'loadProfileAvatar',
        {'characterId': characterId},
      );
    } on PlatformException {
      return null;
    }
  }

  Future<bool> saveProfileAvatar(Uint8List bytes, {String? characterId}) async {
    if (!channelAvailableInternal) return false;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<bool>(
            'saveProfileAvatar',
            {'bytes': bytes, 'characterId': characterId},
          ) ??
          false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> deleteProfileAvatar({String? characterId}) async {
    if (!channelAvailableInternal) return;
    try {
      await PlatformSettingsChannel.channel.invokeMethod<void>(
        'deleteProfileAvatar',
        {'characterId': characterId},
      );
    } on PlatformException {
      // Optional local avatar; ignore failed delete attempts.
    }
  }

  Future<ChatAppearanceSettings> loadChatAppearance() async {
    if (!channelAvailableInternal) return const ChatAppearanceSettings();
    try {
      final raw = await PlatformSettingsChannel.channel
          .invokeMethod<Map<dynamic, dynamic>>('getChatAppearance');
      if (raw == null) return const ChatAppearanceSettings();
      final bytes = raw['bytes'];
      final blur = raw['blur'];
      final opacity = raw['opacity'];
      return ChatAppearanceSettings(
        background: bytes is Uint8List ? bytes : null,
        nightBackground: raw['nightBytes'] is Uint8List
            ? raw['nightBytes'] as Uint8List
            : null,
        blur: blur is num ? blur.toDouble() : 0,
        opacity: opacity is num ? opacity.toDouble() : 0.94,
      );
    } on PlatformException {
      return const ChatAppearanceSettings();
    }
  }

  Future<bool> saveChatAppearance(ChatAppearanceSettings value) async {
    if (!channelAvailableInternal) return false;
    try {
      return await PlatformSettingsChannel.channel
              .invokeMethod<bool>('saveChatAppearance', {
                'bytes': value.background,
                'nightBytes': value.nightBackground,
                'blur': value.blur,
                'opacity': value.opacity,
              }) ??
          false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> deleteChatAppearance() async {
    if (!channelAvailableInternal) return;
    try {
      await PlatformSettingsChannel.channel.invokeMethod<void>(
        'deleteChatAppearance',
      );
    } on PlatformException {
      // Cosmetic local settings are non-fatal if storage is unavailable.
    }
  }

  Future<Uint8List?> loadDreamBackground() async {
    if (!channelAvailableInternal) return null;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<Uint8List>(
        'getDreamBackground',
      );
    } on PlatformException {
      return null;
    }
  }

  Future<bool> saveDreamBackground(Uint8List bytes) async {
    if (!channelAvailableInternal) return false;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<bool>(
            'saveDreamBackground',
            {'bytes': bytes},
          ) ??
          false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> deleteDreamBackground() async {
    if (!channelAvailableInternal) return;
    try {
      await PlatformSettingsChannel.channel.invokeMethod<void>(
        'deleteDreamBackground',
      );
    } on PlatformException catch (_) {
      return;
    }
  }

  Future<bool> exportThemeJson(String name, String json) async {
    if (!channelAvailableInternal) return false;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<bool>(
            'exportThemeJson',
            {'name': name, 'json': json},
          ) ??
          false;
    } on PlatformException {
      return false;
    }
  }

  Future<String?> localPresentationDirectory() async {
    if (!channelAvailableInternal) return null;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<String>(
        'localPresentationDirectory',
      );
    } on PlatformException {
      return null;
    }
  }

  Future<YxPrefs> loadAppearancePrefs() async {
    if (!channelAvailableInternal) return const YxPrefs();
    try {
      final raw = await PlatformSettingsChannel.channel
          .invokeMethod<Map<dynamic, dynamic>>('getAppearancePrefs');
      if (raw == null) return const YxPrefs();
      return YxPrefs(
        dreamNarrationSize:
            (raw['dreamNarrationSize'] as num?)?.toDouble().clamp(12, 28) ?? 16,
        dreamChatSize:
            (raw['dreamChatSize'] as num?)?.toDouble().clamp(12, 28) ?? 16,
        dreamDescriptionOpacity:
            (raw['dreamDescriptionOpacity'] as num?)?.toDouble().clamp(0, 1) ??
            .65,
        dreamActionSize:
            (raw['dreamActionSize'] as num?)?.toDouble().clamp(12, 28) ?? 16,
        dreamNarrationColor: (raw['dreamNarrationColor'] as num?)?.toInt(),
        dreamChatColor: (raw['dreamChatColor'] as num?)?.toInt(),
        dreamActionColor: (raw['dreamActionColor'] as num?)?.toInt(),
        showToolActivity: raw['showToolActivity'] != false,
        showReasoning: raw['showReasoning'] != false,
        expandReasoning: raw['expandReasoning'] == true,
        calendarPalette: raw['calendarPalette'] as String? ?? 'jade',
        reasoningOpacity:
            (raw['reasoningOpacity'] as num?)?.toDouble().clamp(0, 1) ?? 0.85,
        infoStrip: raw['infoStrip'] != false,
        fontSize:
            ((raw['fontSize'] is num
                            ? (raw['fontSize'] as num).toDouble()
                            : 16.0)
                        .clamp(14.0, 20.0)
                    as num)
                .toDouble(),
        showYouAvatar: raw['showYouAvatar'] == true,
        showChatTime: raw['showChatTime'] != false,
        nightSilent: raw['nightSilent'] != false,
      );
    } on PlatformException {
      return const YxPrefs();
    }
  }

  Future<void> saveAppearancePrefs(YxPrefs value) async {
    if (!channelAvailableInternal) return;
    try {
      await PlatformSettingsChannel.channel
          .invokeMethod<void>('setAppearancePrefs', {
            'infoStrip': value.infoStrip,
            'dreamNarrationSize': value.dreamNarrationSize,
            'dreamChatSize': value.dreamChatSize,
            'dreamActionSize': value.dreamActionSize,
            'dreamDescriptionOpacity': value.dreamDescriptionOpacity,
            'dreamNarrationColor': value.dreamNarrationColor,
            'dreamChatColor': value.dreamChatColor,
            'dreamActionColor': value.dreamActionColor,
            'showToolActivity': value.showToolActivity,
            'showReasoning': value.showReasoning,
            'expandReasoning': value.expandReasoning,
            'calendarPalette': value.calendarPalette,
            'reasoningOpacity': value.reasoningOpacity,
            'fontSize': value.fontSize,
            'showYouAvatar': value.showYouAvatar,
            'showChatTime': value.showChatTime,
            'nightSilent': value.nightSilent,
          });
    } on PlatformException {
      // Cosmetic preferences remain active for this session if persistence fails.
    }
  }

  // ── 移动端表情包 & 语音播放设置 ───────────────────────────────────────────

  Future<bool> loadStickerEnabled() async {
    if (!channelAvailableInternal) return false;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<bool>(
            'getStickerEnabled',
          ) ??
          false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> saveStickerEnabled(bool value) async {
    if (!channelAvailableInternal) return;
    try {
      await PlatformSettingsChannel.channel.invokeMethod<void>(
        'setStickerEnabled',
        {'value': value},
      );
    } on PlatformException {
      // 表情包开关是可选的；持久化失败不影响运行时状态。
    }
  }

  Future<bool> loadAutoPlayVoice() async {
    if (!channelAvailableInternal) return false;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<bool>(
            'getAutoPlayVoice',
          ) ??
          false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> saveAutoPlayVoice(bool value) async {
    if (!channelAvailableInternal) return;
    try {
      await PlatformSettingsChannel.channel.invokeMethod<void>(
        'setAutoPlayVoice',
        {'value': value},
      );
    } on PlatformException {
      // 语音自动播放开关是可选的；持久化失败不影响运行时状态。
    }
  }

  Future<bool> playTtsAudio(String audioB64) async {
    if (!channelAvailableInternal || audioB64.isEmpty) return false;
    try {
      return await PlatformSettingsChannel.channel.invokeMethod<bool>(
            'playTtsAudio',
            {'audioB64': audioB64},
          ) ??
          false;
    } on PlatformException {
      return false;
    }
  }
}
