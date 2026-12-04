# PresenceKit-mobile：客户端架构拆分与防漂移门禁工单

日期：2026-12-03  
仓库：`cicikat/PresenceKit-mobile`（`Emerald-mobile`）  
基线：`7db8563`  
状态：待执行（按 Phase 0 → Phase 1 → Phase 2 → Phase 3 → Phase 4 顺序分 PR 推进）

---

## 0. 背景与痛点诊断

`Emerald-mobile` 先前已完成 `lib/main.dart` 薄化（~164 行）与 `part`/`part of` 移除，并按 `controllers/`、`services/`、`widgets/`、`models/`、`pages/` 分层；`test/app_shell_structure_test.dart` 也已限制 `app_shell.dart <= 1499` 行。但目前核心功能高度集中在 **8 个千行单体文件**中：

1. [lib/controllers/chat_controller.dart](lib/controllers/chat_controller.dart)：**2,837 行 / 99.8 KB**，单类囊括 50+ 个方法（轮询/WS 接收、Outbox 持久化与排空、会话 grant、中止/删轮次、媒体下载与缓存、Artifact、推理加载、网络状态恢复）；
2. [lib/widgets/chat_widgets.dart](lib/widgets/chat_widgets.dart)：**2,197 行 / 78.6 KB**，单个文件塞了 20+ 个 Widget 类（`ChatTopBar`、`HimMessage`、`YouMessage`、`Composer`、`AnimatedRevealText`、`CanonicalChatImage` 等）；
3. [lib/models/app_models.dart](lib/models/app_models.dart)：**1,981 行 / 66.1 KB**，40+ 个各域数据模型全堆在单文件；
4. [lib/services/backend_client.dart](lib/services/backend_client.dart)：**1,819 行 / 61.6 KB**，全部 REST/SSE/上传端点挤在一个客户端类内；
5. [lib/widgets/capability_widgets.dart](lib/widgets/capability_widgets.dart)：**1,769 行 / 66 KB**（能力面板、诊断卡片、行为测试、OEM 引导 15 个类同文件）；
6. [lib/pages/app_shell.dart](lib/pages/app_shell.dart)：**1,422 行 / 55.3 KB**（逼近 1499 上限，整个 `lib/pages/` 目录仅此 1 个文件）；
7. [lib/services/app_settings_store.dart](lib/services/app_settings_store.dart)：**1,234 行**；[lib/widgets/life_records_widgets.dart](lib/widgets/life_records_widgets.dart)：**1,033 行**；
8. Android 原生层：[MainActivity.kt](android/app/src/main/kotlin/com/presencekit/mobile/MainActivity.kt)（**1,352 行**）与 [MobileNotificationService.kt](android/app/src/main/kotlin/com/presencekit/mobile/MobileNotificationService.kt)（**1,159 行**）。

### 总约束（贯穿全部阶段）
- **禁止照抄桌面稿**：严格遵守 `AGENTS.md`，禁止读取或复用 `docs/reference/desktop-jsx/` 中的组件结构与状态模式。
- **不破坏现有并发与鉴权语义**：保持 `ChatSessionCoordinator` 4 维生成/hydration/history/connection 代际边界与 `SessionScope` 隔离，保持 `BackendClient` 对外签名与现有测试兼容性。
- **渐进安全迁移**：拆分 `app_models.dart` / `chat_widgets.dart` 等被大量测试导入的桶文件时，**允许保留 `export '...'` 聚合导出桶**，先完成物理拆分与职责解耦，再按需迁移调用方导入，避免一次性大改上百处 import。
- **实机保护与基线**：Flutter 3.32.0 / Dart 3.8（不得引入仅新版 SDK 可用的语法如 `RadioGroup`）；严禁卸载或清除正式包 `com.presencekit.mobile`；保持工作区 CRLF。
- **提交规则**：按 `AGENTS.md` 默认规则，每阶段独立提交、验证并合并到 `main`。

---

## Phase 0：建立前端结构与分层防漂移门禁（独立 PR 0）

> **目的**：在现有 `test/app_shell_structure_test.dart` 基础上，建立覆盖整个 `lib/` 与 `android/` 的静态结构门禁，确保现有巨型文件只减不增、分层依赖不倒挂。

新增 `test/flutter_structure_gate_test.dart`（纳入 `flutter test` 自动运行）：
1. **当前单体“只减不增”行数上限**（后续每拆完一个 Phase 同步收紧）：
   - `lib/controllers/chat_controller.dart` `<= 2837`
   - `lib/widgets/chat_widgets.dart` `<= 2197`
   - `lib/models/app_models.dart` `<= 1981`
   - `lib/services/backend_client.dart` `<= 1819`
   - `lib/widgets/capability_widgets.dart` `<= 1769`
   - `lib/pages/app_shell.dart` `<= 1499`（复用既有守卫）
   - `lib/services/app_settings_store.dart` `<= 1234`
   - `lib/widgets/life_records_widgets.dart` `<= 1033`
   - `android/.../MainActivity.kt` `<= 1352`、`MobileNotificationService.kt` `<= 1159`
2. **新增/其余手写源码文件上限**（排除 `lib/l10n/generated/`）：新增或其余 `.dart` / `.kt` 文件 `<= 650` 行。
3. **禁止架构倒挂与 `part` 复活**：
   - `lib/` 禁止重新出现 `part ` / `part of `；
   - `lib/models/` 禁止导入 `controllers/`、`widgets/`、`pages/`、`services/`；
   - `lib/widgets/` 禁止直接导入 `services/backend_client.dart`（UI 不得绕过 Controller 直连网络层；仅允许读取必要纯类型或通过回调/Controller 交互）。

---

## Phase 1：拆分 `chat_controller.dart` 与 `backend_client.dart`（独立 PR 1，最高优先）

### 1.1 拆分 `lib/controllers/chat_controller.dart`（2,837 行 → 主控 <= 650 行）
保持 `ChatController extends ChangeNotifier` 公开方法签名、字段及 `ChatSessionCoordinator` 语义完全不变，将其内部 4 块重逻辑抽成独立协作类（置于 `lib/controllers/chat/`）：
1. `chat_receive_sync.dart`：初始同步（`_startInitialSync`）、5s poll 循环与实时 WS 订阅（`_receiveCycle`、`openMobileRealtime`）、后台通知追赶（`catchUpFromNotification`、`_replayPendingEnvelopes`）及连接切换/前后台恢复；
2. `chat_outbox_queue.dart`：Outbox 持久化（`_restoreOutbox`、`_persistOutgoing`）、排空调度（`_requestOutboxDrain`、`_drainOutbox`）、发送执行与迟到对账（`_executeOutgoing`、`_reconcileLateOutgoing`、`_confirmOutbox`、`skipOutgoing`、`removeFromOutbox`）；
3. `chat_media_artifacts.dart`：规范媒体下载与内存缓存（`loadCanonicalMedia`、`_downloadCanonicalMedia`）、产物下载（`fetchArtifactBytes`）及单回合思考加载（`loadReasoning`）；
4. `chat_turn_actions.dart`：会话 scope grant 获取与校验（`_requirePresenceGrant`、`_withLiveGrant`）、`send`、`stopGeneration`、`deleteRound`、`_applyChatResponse`、`_applyRealtimeFinal`。

### 1.2 拆分 `lib/services/backend_client.dart`（1,819 行 → 传输核心 <= 450 行）
保持 `BackendClient` 类名与全部公开方法不变（可通过内部 `part`/不可取！用**组合子客户端或 Dart `mixin`/`extension` + 私有委托**，严禁使用 `part`/`part of`），拆分到 `lib/services/api/`：
- `backend_transport.dart`：统一 `_endpoint`、`_request`、`_isAllowedBaseUrl`、scoped token header 与异常映射（`BackendException` 等）；
- `chat_api.dart`：`/mobile/chat`、`/mobile/poll`、`/mobile/ack`、`/chat-log/*`、`/chat/media/*`、artifact、reasoning、realtime、conversation control；
- `dream_api.dart`：`/dream/*`；
- `activity_api.dart`：reading / gomoku / chess / dream_seed / mood / garden / diary；
- `settings_api.dart`：prompt assets、lorebook、jailbreak、ambient policy、sensor、voice、session。

---

## Phase 2：拆分 `app_models.dart` 与 `app_settings_store.dart`（独立 PR 2）

1. **拆分 `lib/models/app_models.dart`（1,981 行）**：
   - 在 `lib/models/` 下按域拆出：`chat_models.dart`、`dream_models.dart`、`activity_models.dart`、`garden_diary_models.dart`、`prefs_models.dart`、`backend_status_models.dart`、`poll_outbox_models.dart`；
   - `lib/models/app_models.dart` 暂时保留为纯 `export '...'` 桶文件（<= 30 行），保证全仓及测试零编译中断。
2. **拆分 `lib/services/app_settings_store.dart`（1,234 行）**：
   - 按“连接凭据与节点”、“聊天外观与字体偏好”、“能力开关与本地状态”拆为专责 store helper，`AppSettingsStore` 保留聚合门面与迁移逻辑。

---

## Phase 3：拆分巨型 Widget 文件并瘦身 `app_shell.dart`（独立 PR 3）

1. **拆分 `lib/widgets/chat_widgets.dart`（2,197 行）**到 `lib/widgets/chat/`：
   - `chat_top_bar.dart`（`ChatTopBar`、`FloatingDrawerButton`、`JumpToLatestButton`）
   - `him_message.dart`（`HimMessage`、`TypingHimMessage`、`AnimatedRevealText`、`JumpingDots`）
   - `you_message.dart`（`YouMessage`、`_ImageCaptionBubble`、`UserAttachmentCard`）
   - `composer.dart`（`Composer`、`ReplyPreviewBar`、`_QuoteBar`）
   - `chat_media_widgets.dart`（`StickerImage`、`CanonicalChatImage`、`MetaLine`、`_ChatDateDivider`）
   - `lib/widgets/chat_widgets.dart` 可先保留纯 `export '...'` 桶文件。
2. **拆分 `lib/widgets/capability_widgets.dart`（1,769 行）**到 `lib/widgets/capability/`：
   - 拆出核心弹窗 `capability_sheet.dart`、诊断卡片 `diagnostics_cards.dart`、调试与测试面板 `behavior_test_panels.dart`（`BehaviorTestPanel`、`BackgroundDeliveryTestPanel`、`PhoneControlTestPanel`）及 `oem_guide_widgets.dart`。
3. **拆分 `lib/widgets/life_records_widgets.dart`（1,033 行）**到 `lib/widgets/life_records/`（列表卡片、编辑表单、筛选/同步状态栏）。
4. **瘦身 `lib/pages/app_shell.dart`（1,422 行 → <= 750 行）**：
   - 把侧栏抽屉、页面路由内容构建与安全确认弹窗（Token/节点/Origin 弹窗）抽到 `lib/pages/shell/` 子文件，保留 `app_shell.dart` 作为纯 DI 与生命周期组合根。

---

## Phase 4：拆分 Android 原生层并收紧门禁（独立 PR 4）

1. **拆分 `MainActivity.kt`（1,352 行）**：
   - 按 `MethodChannel` 职责拆出独立 Bridge 类（如 `channels/DeviceControlBridge.kt`、`channels/MediaPickerBridge.kt`、`channels/PermissionBridge.kt`），`MainActivity.kt` 仅保留生命周期与频道绑定（`<= 450` 行）。
2. **拆分 `MobileNotificationService.kt`（1,159 行）**：
   - 拆出 `SseSignalSubscriber.kt`、`NotificationBuilder.kt`、`AlarmCatchupScheduler.kt`，`MobileNotificationService.kt` 降至 `<= 450` 行。
3. **收紧 `test/flutter_structure_gate_test.dart` 上限**：
   - 将原 8 个 Dart 豁免上限及 2 个 Kotlin 文件上限全部收紧到拆分后健康体量（如单文件 `<= 600` 行、`app_shell.dart <= 750` 行、桶文件 `<= 60` 行），随 CI `flutter test` 永久拦截架构漂移。

---

## 验收命令清单（每阶段必跑并如实记录）

```powershell
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
# 若改动 android/ 原生层或验证 FinanceTest：
Push-Location android; .\gradlew.bat :app:testDevDebugUnitTest --console=plain; Pop-Location
```
（禁止在测试中使用 `adb uninstall` / `pm clear` 触碰已安装的正式包 `com.presencekit.mobile`。）
