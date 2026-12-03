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

enum AppRoute {
  chat,
  dream,
  diary,
  garden,
  activity,
  lifeRecords,
  conversationCalendar,
}

extension AppRouteLabel on AppRoute {
  String get label {
    switch (this) {
      case AppRoute.conversationCalendar:
        return 'Conversations';
      case AppRoute.lifeRecords:
        return '生活记录';
      case AppRoute.chat:
        return '主对话';
      case AppRoute.dream:
        return '梦境';
      case AppRoute.diary:
        return '日记';
      case AppRoute.garden:
        return '花园';
      case AppRoute.activity:
        return '活动';
    }
  }
}

class YxPrefs {
  const YxPrefs({
    this.calendarPalette = 'jade',
    this.infoStrip = true,
    this.dreamNarrationSize = 16,
    this.dreamChatSize = 16,
    this.dreamActionSize = 16,
    this.dreamDescriptionOpacity = 0.65,
    this.dreamNarrationColor,
    this.dreamChatColor,
    this.dreamActionColor,
    this.showToolActivity = true,
    this.showReasoning = true,
    this.expandReasoning = false,
    this.reasoningOpacity = 0.85,
    this.fontSize = 16,
    this.showYouAvatar = false,
    this.showChatTime = true,
    this.proactiveRate = 'mid',
    this.nightSilent = true,
    this.chatBackground,
    this.nightChatBackground,
    this.dreamBackground,
    this.chatBackgroundBlur = 0,
    this.chatBubbleOpacity = 0.94,
  });

  final String calendarPalette;
  final bool infoStrip;
  final double dreamNarrationSize;
  final double dreamChatSize;
  final double dreamActionSize;
  final double dreamDescriptionOpacity;
  final int? dreamNarrationColor;
  final int? dreamChatColor;
  final int? dreamActionColor;
  final bool showToolActivity;
  final bool showReasoning;
  final bool expandReasoning;
  final double reasoningOpacity;
  final double fontSize;
  final bool showYouAvatar;
  final bool showChatTime;
  final String proactiveRate;
  final bool nightSilent;
  final Uint8List? chatBackground;
  final Uint8List? nightChatBackground;

  /// Local-only Dream scene backdrop; never sent to the backend.
  final Uint8List? dreamBackground;
  final double chatBackgroundBlur;
  final double chatBubbleOpacity;

  YxPrefs copyWith({
    String? calendarPalette,
    bool? infoStrip,
    double? dreamNarrationSize,
    double? dreamChatSize,
    double? dreamActionSize,
    double? dreamDescriptionOpacity,
    int? dreamNarrationColor,
    int? dreamChatColor,
    int? dreamActionColor,
    bool? showToolActivity,
    bool? showReasoning,
    bool? expandReasoning,
    double? reasoningOpacity,
    double? fontSize,
    bool? showYouAvatar,
    bool? showChatTime,
    String? proactiveRate,
    bool? nightSilent,
    Uint8List? chatBackground,
    Uint8List? nightChatBackground,
    bool clearChatBackground = false,
    bool clearNightChatBackground = false,
    Uint8List? dreamBackground,
    bool clearDreamBackground = false,
    double? chatBackgroundBlur,
    double? chatBubbleOpacity,
  }) {
    return YxPrefs(
      calendarPalette: calendarPalette ?? this.calendarPalette,
      infoStrip: infoStrip ?? this.infoStrip,
      dreamNarrationSize: dreamNarrationSize ?? this.dreamNarrationSize,
      dreamChatSize: dreamChatSize ?? this.dreamChatSize,
      dreamActionSize: dreamActionSize ?? this.dreamActionSize,
      dreamDescriptionOpacity:
          dreamDescriptionOpacity ?? this.dreamDescriptionOpacity,
      dreamNarrationColor: dreamNarrationColor ?? this.dreamNarrationColor,
      dreamChatColor: dreamChatColor ?? this.dreamChatColor,
      dreamActionColor: dreamActionColor ?? this.dreamActionColor,
      showToolActivity: showToolActivity ?? this.showToolActivity,
      showReasoning: showReasoning ?? this.showReasoning,
      expandReasoning: expandReasoning ?? this.expandReasoning,
      reasoningOpacity: reasoningOpacity ?? this.reasoningOpacity,
      fontSize: fontSize ?? this.fontSize,
      showYouAvatar: showYouAvatar ?? this.showYouAvatar,
      showChatTime: showChatTime ?? this.showChatTime,
      proactiveRate: proactiveRate ?? this.proactiveRate,
      nightSilent: nightSilent ?? this.nightSilent,
      chatBackground: clearChatBackground
          ? null
          : chatBackground ?? this.chatBackground,
      nightChatBackground: clearNightChatBackground
          ? null
          : nightChatBackground ?? this.nightChatBackground,
      dreamBackground: clearDreamBackground
          ? null
          : (dreamBackground ?? this.dreamBackground),
      chatBackgroundBlur: chatBackgroundBlur ?? this.chatBackgroundBlur,
      chatBubbleOpacity: chatBubbleOpacity ?? this.chatBubbleOpacity,
    );
  }
}

class ChatAppearanceSettings {
  const ChatAppearanceSettings({
    this.background,
    this.nightBackground,
    this.blur = 0,
    this.opacity = 0.94,
  });

  final Uint8List? background;
  final Uint8List? nightBackground;
  final double blur;
  final double opacity;
}

class YxPalette {
  static const colorKeys = <String>[
    'surface',
    'surfaceSoft',
    'surfaceDeep',
    'surfaceEdge',
    'ink1',
    'ink2',
    'ink3',
    'ink4',
    'character',
    'characterDeep',
    'characterSoft',
    'characterOn',
    'danger',
    'warn',
    'ok',
    'send',
    'userBubble',
    'userBubbleText',
    'scrim',
  ];

  const YxPalette({
    required this.surface,
    required this.surfaceSoft,
    required this.surfaceDeep,
    required this.surfaceEdge,
    required this.ink1,
    required this.ink2,
    required this.ink3,
    required this.ink4,
    required this.character,
    required this.characterDeep,
    required this.characterSoft,
    required this.characterOn,
    required this.danger,
    required this.warn,
    required this.ok,
    required this.send,
    required this.userBubble,
    required this.userBubbleText,
    required this.scrim,
  });

  final Color surface;
  final Color surfaceSoft;
  final Color surfaceDeep;
  final Color surfaceEdge;
  final Color ink1;
  final Color ink2;
  final Color ink3;
  final Color ink4;
  final Color character;
  final Color characterDeep;
  final Color characterSoft;
  final Color characterOn;
  final Color danger;
  final Color warn;
  final Color ok;
  final Color send;
  final Color userBubble;
  final Color userBubbleText;
  final Color scrim;

  YxPalette copyWith({
    Color? surface,
    Color? surfaceSoft,
    Color? surfaceDeep,
    Color? surfaceEdge,
    Color? ink1,
    Color? ink2,
    Color? ink3,
    Color? ink4,
    Color? character,
    Color? characterDeep,
    Color? characterSoft,
    Color? characterOn,
    Color? danger,
    Color? warn,
    Color? ok,
    Color? send,
    Color? userBubble,
    Color? userBubbleText,
    Color? scrim,
  }) {
    return YxPalette(
      surface: surface ?? this.surface,
      surfaceSoft: surfaceSoft ?? this.surfaceSoft,
      surfaceDeep: surfaceDeep ?? this.surfaceDeep,
      surfaceEdge: surfaceEdge ?? this.surfaceEdge,
      ink1: ink1 ?? this.ink1,
      ink2: ink2 ?? this.ink2,
      ink3: ink3 ?? this.ink3,
      ink4: ink4 ?? this.ink4,
      character: character ?? this.character,
      characterDeep: characterDeep ?? this.characterDeep,
      characterSoft: characterSoft ?? this.characterSoft,
      characterOn: characterOn ?? this.characterOn,
      danger: danger ?? this.danger,
      warn: warn ?? this.warn,
      ok: ok ?? this.ok,
      send: send ?? this.send,
      userBubble: userBubble ?? this.userBubble,
      userBubbleText: userBubbleText ?? this.userBubbleText,
      scrim: scrim ?? this.scrim,
    );
  }

  String toJsonString() {
    return jsonEncode(toArgbMap());
  }

  Map<String, int> toArgbMap() {
    return {
      'surface': surface.toARGB32(),
      'surfaceSoft': surfaceSoft.toARGB32(),
      'surfaceDeep': surfaceDeep.toARGB32(),
      'surfaceEdge': surfaceEdge.toARGB32(),
      'ink1': ink1.toARGB32(),
      'ink2': ink2.toARGB32(),
      'ink3': ink3.toARGB32(),
      'ink4': ink4.toARGB32(),
      'character': character.toARGB32(),
      'characterDeep': characterDeep.toARGB32(),
      'characterSoft': characterSoft.toARGB32(),
      'characterOn': characterOn.toARGB32(),
      'danger': danger.toARGB32(),
      'warn': warn.toARGB32(),
      'ok': ok.toARGB32(),
      'send': send.toARGB32(),
      'userBubble': userBubble.toARGB32(),
      'userBubbleText': userBubbleText.toARGB32(),
      'scrim': scrim.toARGB32(),
    };
  }

  Map<String, String> toHexMap() {
    return toArgbMap().map(
      (key, value) => MapEntry(
        key,
        '#${value.toRadixString(16).padLeft(8, '0').toUpperCase()}',
      ),
    );
  }

  static YxPalette? fromJsonString(String? raw, {YxPalette? fallback}) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return fromColorMap(decoded, fallback: fallback);
    } catch (_) {
      return null;
    }
  }

  static YxPalette? fromColorMap(
    Map<String, dynamic> decoded, {
    YxPalette? fallback,
    bool requireAll = false,
  }) {
    try {
      if (requireAll && colorKeys.any((key) => !decoded.containsKey(key))) {
        return null;
      }
      final base = fallback ?? YxPalette.light;
      return base.copyWith(
        surface: _colorFromJson(decoded['surface'], base.surface),
        surfaceSoft: _colorFromJson(decoded['surfaceSoft'], base.surfaceSoft),
        surfaceDeep: _colorFromJson(decoded['surfaceDeep'], base.surfaceDeep),
        surfaceEdge: _colorFromJson(decoded['surfaceEdge'], base.surfaceEdge),
        ink1: _colorFromJson(decoded['ink1'], base.ink1),
        ink2: _colorFromJson(decoded['ink2'], base.ink2),
        ink3: _colorFromJson(decoded['ink3'], base.ink3),
        ink4: _colorFromJson(decoded['ink4'], base.ink4),
        character: _colorFromJson(decoded['character'], base.character),
        characterDeep: _colorFromJson(
          decoded['characterDeep'],
          base.characterDeep,
        ),
        characterSoft: _colorFromJson(
          decoded['characterSoft'],
          base.characterSoft,
        ),
        characterOn: _colorFromJson(decoded['characterOn'], base.characterOn),
        danger: _colorFromJson(decoded['danger'], base.danger),
        warn: _colorFromJson(decoded['warn'], base.warn),
        ok: _colorFromJson(decoded['ok'], base.ok),
        send: _colorFromJson(decoded['send'], base.send),
        userBubble: _colorFromJson(decoded['userBubble'], base.userBubble),
        userBubbleText: _colorFromJson(
          decoded['userBubbleText'],
          base.userBubbleText,
        ),
        scrim: _colorFromJson(decoded['scrim'], base.scrim),
      );
    } catch (_) {
      return null;
    }
  }

  static Color _colorFromJson(Object? raw, Color fallback) {
    if (raw is String) {
      final normalized = raw.trim().replaceFirst('#', '');
      if (RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(normalized)) {
        return Color(int.parse('FF$normalized', radix: 16));
      }
      if (RegExp(r'^[0-9a-fA-F]{8}$').hasMatch(normalized)) {
        return Color(int.parse(normalized, radix: 16));
      }
    }
    final value = raw is int ? raw : int.tryParse(raw?.toString() ?? '');
    if (value == null) return fallback;
    return Color.fromARGB(
      (value >> 24) & 0xff,
      (value >> 16) & 0xff,
      (value >> 8) & 0xff,
      value & 0xff,
    );
  }

  static const light = YxPalette(
    surface: Color(0xFFECE3D0),
    surfaceSoft: Color(0xFFF1E8D6),
    surfaceDeep: Color(0xFFE3D7BF),
    surfaceEdge: Color(0xFFD0BF96),
    ink1: Color(0xFF2A1F18),
    ink2: Color(0xFF5A4A3A),
    ink3: Color(0xFF8A7A66),
    ink4: Color(0xFFB5A88E),
    character: Color(0xFF1F3A2E),
    characterDeep: Color(0xFF14271F),
    characterSoft: Color(0xFFDCE3D6),
    characterOn: Color(0xFFF1E9D6),
    danger: Color(0xFF8B3A2B),
    warn: Color(0xFFB8893A),
    ok: Color(0xFF4A6B40),
    send: Color(0xFFB6553F),
    userBubble: Color(0xFF1F1812),
    userBubbleText: Color(0xFFECE3D0),
    scrim: Color(0x990F0B07),
  );

  static const dark = YxPalette(
    surface: Color(0xFF101418),
    surfaceSoft: Color(0xFF101418),
    surfaceDeep: Color(0xFF2A1F18),
    surfaceEdge: Color(0xFF653D5D),
    ink1: Color(0xFFE8DCC0),
    ink2: Color(0xFFB5A488),
    ink3: Color(0xFF897A5F),
    ink4: Color(0xFF5A4E3A),
    character: Color(0xFFF0D7E5),
    characterDeep: Color(0xFF2A3038),
    characterSoft: Color(0xFF1F3A2E),
    characterOn: Color(0xFFECE3D0),
    danger: Color(0xFFC76851),
    warn: Color(0xFFD4A256),
    ok: Color(0xFF88A589),
    send: Color(0xFFC76851),
    userBubble: Color(0xFFE8DCC0),
    userBubbleText: Color(0xFF101418),
    scrim: Color(0xB3000000),
  );
}
