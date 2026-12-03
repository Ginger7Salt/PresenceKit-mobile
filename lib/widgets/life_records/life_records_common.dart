// Life-records widget split from life_records_widgets.dart (Phase 3).
// Bodies are verbatim; shared private helpers and the thumbnail widget
// were renamed public because Dart privates cannot cross libraries.

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../controllers/life_records_controller.dart';
import '../../services/app_settings_store.dart';
import '../../l10n/l10n.dart';
import '../../models/app_models.dart';
import '../../models/life_record.dart';
import '../common_widgets.dart';
import '../../controllers/finance_controller.dart';
import '../finance_widgets.dart';


String lifeCategory(AppLocalizations l, String value) => switch (value) {
  'diet' => l.lifeDiet,
  'bill' => l.lifeBill,
  'cart' => l.lifeCart,
  _ => l.lifeAll,
};

String lifeStatus(AppLocalizations l, String? value) => switch (value) {
  'ready' => l.lifeConnected,
  'auth' || 'http_401' => l.lifeAuth,
  'forbidden' || 'http_403' => l.lifeForbidden,
  'unsupported' || 'http_404' || 'http_501' => l.lifeNotIntegrated,
  'disabled' => l.lifeDisabled,
  'setup_required' || 'origin_untrusted' => l.lifeSetup,
  'account_changed' => l.lifeAccountChanged,
  'conflict' => l.lifeConflict,
  'stale_revision' => l.lifeStaleEditor,
  'conflict_unavailable' => l.lifeRejected,
  'queue_full' => l.lifeQueueFull,
  'image_too_large' => l.lifeImageTooLarge,
  'unsupported_platform' => l.lifeAndroidOnly,
  'rejected' || 'invalid_response' => l.lifeRejected,
  'rate_limited' || 'http_429' => l.lifeRateLimited,
  'storage_error' => l.lifeStorageError,
  'offline' => l.lifeOffline,
  'foreground_only' => l.lifeForegroundOnly,
  _ => l.lifeWaiting,
};

Color lifeReadableDanger(YxPalette c) => c.surfaceSoft.computeLuminance() < 0.4
    ? const Color(0xFFFF8A80)
    : const Color(0xFFB3261E);

ThemeData lifeRecordTheme(ThemeData theme, YxPalette c) => theme.copyWith(
  colorScheme:
      ColorScheme.fromSeed(
        seedColor: c.character,
        brightness: c.surface.computeLuminance() < 0.4
            ? Brightness.dark
            : Brightness.light,
        surface: c.surface,
        onSurface: c.ink1,
        error: lifeReadableDanger(c),
      ).copyWith(
        primary: c.ink1,
        onPrimary: c.surface,
        secondaryContainer: c.surfaceEdge,
        onSecondaryContainer: c.ink1,
        onSurfaceVariant: c.ink2,
        outline: c.ink2,
      ),
  dialogTheme: DialogThemeData(
    backgroundColor: c.surface,
    surfaceTintColor: Colors.transparent,
    titleTextStyle: TextStyle(color: c.ink1, fontSize: 20),
    contentTextStyle: TextStyle(color: c.ink1, fontSize: 14),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: c.surfaceSoft,
    labelStyle: TextStyle(color: c.ink2),
    hintStyle: TextStyle(color: c.ink2),
    border: const OutlineInputBorder(),
  ),
  textSelectionTheme: TextSelectionThemeData(
    cursorColor: c.ink1,
    selectionColor: c.ink3.withValues(alpha: .3),
  ),
  iconTheme: theme.iconTheme.copyWith(color: c.ink2),
  primaryIconTheme: theme.primaryIconTheme.copyWith(color: c.ink1),
  textTheme: theme.textTheme.apply(bodyColor: c.ink1, displayColor: c.ink1),
);

ButtonStyle recordActionStyle(Color color) => TextButton.styleFrom(
  foregroundColor: color,
  minimumSize: Size.zero,
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  textStyle: const TextStyle(fontSize: 12, height: 1.4),
);
