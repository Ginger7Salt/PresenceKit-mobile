import 'package:flutter/services.dart';

import '../models/app_models.dart';
import '../models/background_status.dart';
import '../models/battery_status.dart';
import '../models/screen_context.dart';
import 'platform_settings_channel.dart';
import 'app_settings/appearance_settings.dart';
import 'app_settings/capability_state_settings.dart';
import 'app_settings/connection_settings.dart';

/// Facade for the platform settings channel.
///
/// Phase 2 split: method groups live in the mixins under
/// `app_settings/` (connection credentials/nodes, appearance/media,
/// capability switches/local state) and are mixed in below. The public
/// API of this class is unchanged.
class AppSettingsStore
    with ConnectionSettings, AppearanceSettings, CapabilityStateSettings {
  // `flutter test` always runs as the host OS (e.g. windows), so
  // `Platform.isAndroid` is never true there. This lets contract tests force
  // the channel path without touching production behavior.
  static bool get debugForceChannelAvailable =>
      PlatformSettingsChannel.debugForceChannelAvailable;

  static set debugForceChannelAvailable(bool value) =>
      PlatformSettingsChannel.debugForceChannelAvailable = value;

  bool get channelAvailableInternal => PlatformSettingsChannel.available;

  const AppSettingsStore();
}
