import 'dart:async';

import 'package:flutter/material.dart';

import '../../controllers/attachment_coordinator.dart';
import '../../controllers/capability_settings_controller.dart';
import '../../controllers/chat_controller.dart';
import '../../controllers/vault_controller.dart';
import '../../controllers/life_records_controller.dart';
import '../../controllers/connection_controller.dart';
import '../../controllers/device_controller.dart';
import '../../controllers/dream_controller.dart';
import '../../controllers/diary_controller.dart';
import '../../controllers/garden_controller.dart';
import '../../controllers/locale_controller.dart';
import '../../controllers/profile_appearance_controller.dart';
import '../../controllers/profile_status_controller.dart';
import '../../controllers/theme_controller.dart';
import '../../controllers/personalization_controller.dart';
import '../../controllers/voice_input_controller.dart';
import '../../models/app_models.dart';
import '../../models/screen_context.dart';
import '../../services/backend_client.dart';
import '../../services/device_services.dart';

abstract interface class ShellHost {
  BuildContext get context;
  bool get mounted;
  void setState(VoidCallback fn);
  ConnectionController get connectionController;
  YxPalette get c;
  Future<String?> normalizeBackendBaseUrl(String raw);
  Future<bool> ensureTrustedBackendOrigin(String normalized);
  String get backendBaseUrl;
  String? get backendError;
  set backendError(String? value);
  String get adminToken;
  BackendClient get backend;
  Future<void> invalidateIdentity({
    required bool realmChanged,
    bool restartSync = false,
  });
  bool get hasAdminToken;
  CapabilitySettingsController get capabilitySettings;
  String get ownerUserId;
  RegExp get safeOwnerUserIdPattern;
  Future<bool> changeBackendBaseUrl(String raw);
  RegExp get safeRelayTopicPattern;
  ThemeController get themeController;
  ProfileAppearanceController get profileAppearance;
  YxPrefs get prefs;
  Future<void> importDreamBackground();
  Future<void> resetDreamBackground();
  DeviceController get deviceController;
  VoiceInputController get voiceInputController;
  String localizeVoiceError(String error);
  String requireAdminToken();
  ChatController get chatController;
  VaultController get vaultController;
  bool get isForeground;
  void openVaultPage();
  GardenController get gardenController;
  String? get currentCharacterId;
  DeviceControlService get deviceService;
  Future<void> changeBackgroundNotifications(bool enabled);
  Future<void> changeScreenContextUploadEnabled(bool enabled);
  Future<void> testBackendConnectivity();
  Future<void> pushScreenContextOnce({bool silent = false});
  Future<ScreenContextSnapshot?> captureScreenContextForDebug({
    bool silent = false,
  });
  Future<void> pushScreenContextSnapshot(
    ScreenContextSnapshot snapshot, {
    bool silent = false,
  });
  Future<void> pushBehaviorTest(String kind);
  Future<void> openBackendSettings();
  DreamController get dreamController;
  PersonalizationController get personalization;
  LocaleController get localeController;
  ProfileStatusController get profileStatusController;
  RelayStatusService get relayService;
  Future<void> loadPromptAssets();
  Future<void> openThemePresetManager({bool? selectingDark});
  Widget buildProfile({VoidCallback? onChanged});
  String get profileDisplayName;
  Future<void> importChatBackground({bool night = false});
  Future<void> resetChatBackground({bool night = false});
  void openCapabilityCheck({bool controlsOnly = false});
  Future<void> openDreamAppearance();
  Future<void> editProfileName();
  Future<void> importProfileAvatar();
  Future<void> resetProfileAvatar();
  Future<void> openAdminTokenSettings({bool required = false});
  Future<void> openRelaySettings();
  Future<void> pickAndUploadFile();
  Future<void> pickAndUploadImages();
  AttachmentCoordinator get attachments;
  Future<void> selectSessionCharacter(String characterId);
  AppRoute get route;
  set route(AppRoute value);
  void pickRoute(AppRoute route);
  void openSettings();
  GlobalKey<ScaffoldState> get scaffoldKey;
  Widget buildRouteContent();
  LifeRecordsController get lifeRecordsController;
  void openAttach();
  Future<void> lockScreenNow();
  Future<void> requestOrderAssistantPermission();
  Future<void> openShoppingApp(String target, String label);
  Future<void> showOrderBubble(String target, String label);
  Future<String?> startVoiceRecording();
  Future<VoiceInputResult> stopVoiceRecordingAndTranscribe();
  Future<void> wakeFromDream();
  DiaryController get diaryController;
}
