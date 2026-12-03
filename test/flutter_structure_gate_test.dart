import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Structure gate (Phase 0, 2026-12-03; final state after Phase 4).
//
// Phase 1-3 splits landed: backend_client.dart is a 318-line facade
// over lib/services/api/; app_models.dart and the three widget
// monoliths are thin export barrels (<= 10 lines) over domain files;
// app_settings_store.dart is a 32-line facade over app_settings/
// mixins. Remaining caps above the generic limit are documented
// indivisible units: ChatController and _CompanionAppState are single
// classes whose members cross-reference one private state pool (Dart
// privates cannot cross libraries and part/part of is banned by this
// gate), capability_sheet's State class is ~630 lines by itself, and
// the two Kotlin monoliths are single Activity/Service classes - all
// capped at measured size so they can only shrink. The generic cap
// stays at 650 because three split files sit at 634-646 lines.
// Phase 0 structure gate (2026-12-03).
//
// Caps below are the line counts measured on main HEAD 2ba123b, which is
// one commit past the work-order baseline 7db8563. Every monolith had
// already grown past the numbers quoted in the work order, so the measured
// values are used as the "only shrink, never grow" ceilings. Tighten a cap
// in the same change that shrinks its file; never raise one.
const Map<String, int> _lineCaps = <String, int>{
  // Work-order monoliths (measured 2026-12-03).
  'lib/controllers/chat_controller.dart': 2904,
  'lib/widgets/chat_widgets.dart': 10,
  'lib/models/app_models.dart': 10,
  'lib/services/backend_client.dart': 318,
  'lib/widgets/capability_widgets.dart': 6,
  // Measured 1497: tighter than the legacy 1499 guard in
  // app_shell_structure_test.dart, which stays in force as well.
  'lib/pages/app_shell.dart': 1497,
  'lib/services/app_settings_store.dart': 32,
  'lib/widgets/life_records_widgets.dart': 6,
  // Phase 3: _CapabilitySheetState alone is ~630 lines and cannot be
  // split further without changing state logic; capped at measured size.
  'lib/widgets/capability/capability_sheet.dart': 739,
  'android/app/src/main/kotlin/com/presencekit/mobile/MainActivity.kt': 1407,
  'android/app/src/main/kotlin/com/presencekit/mobile/MobileNotificationService.kt':
      1229,
  // Pre-existing files already over the generic 650-line cap when this gate
  // was introduced. They are exempted at their measured size only, so they
  // can shrink but never grow.
  'lib/widgets/settings_editor_widgets.dart': 1013,
  'lib/widgets/theme_widgets.dart': 837,
  'lib/widgets/settings_widgets.dart': 815,
  'android/app/src/main/kotlin/com/presencekit/mobile/YexuanAccessibilityService.kt':
      723,
  'lib/widgets/conversation_calendar_widgets.dart': 686,
};

const int _genericLineCap = 650;

// Pre-existing `lib/widgets/` files that import the backend client directly.
// The exemption is exact per file and import URI: a new file, or the same
// file importing the client through a different URI, fails the gate.
const Map<String, String> _widgetBackendClientAllowlist = <String, String>{
  'lib/widgets/activity_widgets.dart': '../services/backend_client.dart',
  'lib/widgets/capability/capability_sheet.dart':
      '../../services/backend_client.dart',
  'lib/widgets/capability/behavior_test_panels.dart':
      '../../services/backend_client.dart',
  'lib/widgets/chat_artifact_widgets.dart': '../services/backend_client.dart',
  'lib/widgets/chess_widgets.dart': '../services/backend_client.dart',
  'lib/widgets/conversation_calendar_widgets.dart':
      '../services/backend_client.dart',
  'lib/widgets/gomoku_widgets.dart': '../services/backend_client.dart',
  'lib/widgets/reading_widgets.dart': '../services/backend_client.dart',
};

String _normalise(String path) => path.replaceAll('\\', '/');

bool _isGeneratedDart(String path) =>
    path.startsWith('lib/l10n/generated/');

List<File> _dartFilesUnderLib() {
  return Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => _normalise(file.path).endsWith('.dart'))
      .where((file) => !_isGeneratedDart(_normalise(file.path)))
      .toList();
}

List<File> _kotlinFilesUnderAndroid() {
  return Directory('android')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => _normalise(file.path).endsWith('.kt'))
      // Build output is not hand-written source.
      .where((file) => !_normalise(file.path).contains('/build/'))
      .toList();
}

Iterable<String> _importUris(String source) sync* {
  final importPattern = RegExp(
    r'''^\s*import\s+['"]([^'"]+)['"]''',
    multiLine: true,
  );
  for (final match in importPattern.allMatches(source)) {
    yield match.group(1)!;
  }
}

// True when a models/ file imports one of this package's upper layers.
// Only relative imports and this package's own package: URIs count;
// package:flutter/services.dart and similar SDK libraries do not.
bool _importsUpperLayer(String uri) {
  const layers = <String>['controllers', 'widgets', 'pages', 'services'];
  if (uri.startsWith('package:presencekit_mobile/')) {
    final rest = uri.substring('package:presencekit_mobile/'.length);
    return layers.any((layer) => rest.startsWith('$layer/'));
  }
  if (uri.startsWith('package:') || uri.startsWith('dart:')) {
    return false;
  }
  return uri
      .split('/')
      .any((segment) => layers.contains(segment));
}

bool _isBackendClientImport(String uri) {
  return uri == 'services/backend_client.dart' ||
      uri.endsWith('/services/backend_client.dart') ||
      uri == 'package:presencekit_mobile/services/backend_client.dart';
}

void main() {
  group('flutter structure gate', () {
    test('monolith and exempted files only shrink from the Phase 0 caps', () {
      for (final entry in _lineCaps.entries) {
        final file = File(entry.key);
        expect(
          file.existsSync(),
          isTrue,
          reason: 'Capped file is missing: ${entry.key}',
        );
        final lineCount = file.readAsLinesSync().length;
        expect(
          lineCount,
          lessThanOrEqualTo(entry.value),
          reason:
              '${entry.key} has $lineCount lines, over its Phase 0 cap of '
              '${entry.value}. Split it instead of growing it, and tighten '
              'the cap in _lineCaps with the split.',
        );
      }
    });

    test('every other hand-written Dart/Kotlin file stays within 650 lines',
        () {
      final offenders = <String>[];
      for (final file in <File>[..._dartFilesUnderLib(),
          ..._kotlinFilesUnderAndroid()]) {
        final path = _normalise(file.path);
        if (_lineCaps.containsKey(path)) {
          continue;
        }
        final lineCount = file.readAsLinesSync().length;
        if (lineCount > _genericLineCap) {
          offenders.add('$path: $lineCount lines');
        }
      }
      expect(
        offenders,
        isEmpty,
        reason:
            'Files over the $_genericLineCap-line generic cap:\n'
            '${offenders.join('\n')}',
      );
    });

    test('part and part of do not return under lib/', () {
      final partPattern = RegExp(
        r'''^\s*part\s+(of\s+)?['"]''',
        multiLine: true,
      );
      final offenders = <String>[];
      for (final file in _dartFilesUnderLib()) {
        if (partPattern.hasMatch(file.readAsStringSync())) {
          offenders.add(_normalise(file.path));
        }
      }
      expect(
        offenders,
        isEmpty,
        reason: 'part/part of found in:\n${offenders.join('\n')}',
      );
    });

    test('lib/models does not import controllers, widgets, pages or services',
        () {
      final offenders = <String>[];
      for (final file in _dartFilesUnderLib()) {
        final path = _normalise(file.path);
        if (!path.startsWith('lib/models/')) {
          continue;
        }
        for (final uri in _importUris(file.readAsStringSync())) {
          if (_importsUpperLayer(uri)) {
            offenders.add('$path -> $uri');
          }
        }
      }
      expect(
        offenders,
        isEmpty,
        reason:
            'lib/models must stay a leaf layer. Forbidden imports:\n'
            '${offenders.join('\n')}',
      );
    });

    test('lib/widgets does not import services/backend_client.dart directly',
        () {
      final offenders = <String>[];
      for (final file in _dartFilesUnderLib()) {
        final path = _normalise(file.path);
        if (!path.startsWith('lib/widgets/')) {
          continue;
        }
        for (final uri in _importUris(file.readAsStringSync())) {
          if (!_isBackendClientImport(uri)) {
            continue;
          }
          if (_widgetBackendClientAllowlist[path] == uri) {
            continue;
          }
          offenders.add('$path -> $uri');
        }
      }
      expect(
        offenders,
        isEmpty,
        reason:
            'Widgets must go through a controller instead of importing the '
            'backend client directly. New violations:\n'
            '${offenders.join('\n')}',
      );
    });
  });
}
