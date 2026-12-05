# PresenceKit-mobile：v2 雾笺 UI 重构、Muse 空间与全量能力对齐工单

日期：2026-12-05  
仓库：`cicikat/PresenceKit-mobile`（`Emerald-mobile`，协同依赖 `Emerald-presence` 用户侧接口）  
视觉与交互真值：[PresenceKit_Mobile_v2_Wujian.html](file:///d:/ai/Emerald-mobile/cc-tasks/PresenceKit_Mobile_v2_Wujian.html)  
结构与门禁基线：[test/flutter_structure_gate_test.dart](../test/flutter_structure_gate_test.dart)

---

## 0. 工单核心目标与「防偷懒硬门禁」

在保留 `Emerald-mobile` 既有全套业务与 Android 原生能力的基础上，升级为 **《雾笺 Mobile v2》** 架构：
- **视觉灵魂**：保留暖米纸（`#faf9f6`）+ 藕紫灰（`#82728f`）+ 淡紫暗夜（`#24222c`）+ 去气泡信笺排版 + 插画背景墙 + 宋体阅读，作为手机默认主题（仍兼容 `ThemePresetManagerSheet` 预设系统）。
- **导航与信息减噪**：主界面收口为 **3 Tab 底栏（对话 / 空间 / 生活）** + **分层左滑抽屉（入梦 / 一起做事 / 阅读外观 / 手机设置）**；去掉笨重常驻系统滚动条。
- **单入口与预留规范**：最右上角图标点击**直接切换日/夜主题**（单页不留第二个日夜切换入口）；右上角时钟位置保留占位、暂不绑定跳转。
- **能力零缩水**：完整保留手机现有能力——上滑回最新消息浮标、真实 `QuoteBar` 引用回复、`deleteRound` 删除回合、`ReasoningPanel` 思考过程、`ToolActivityRow`、`chat_artifact` 沙盒预览、停止生成、语音输入、`ntfy` 后台推送、生活记录拍照、记忆日历、陪伴花园、购物助手无障碍及能力检查诊断页。

### 六条反偷懒红线（违反任一条即判定该阶段验收失败）

1. **禁止“只改主题色假装升级”**：不得仅改 `YxPalette` 颜色而保留旧的 7 项抽屉平铺路由、未对齐输入框或旧平铺白板抽屉。
2. **禁止“破坏底层核心链路与分层架构”**：`ChatController`（轮询/WS/Outbox/媒体/Artifact/推理）、`ChatSessionCoordinator` 4 维代际隔离、`BackendClient`、`PlatformSettingsChannel`、`MobileNotificationService`、`MainActivity` 必须完整保留。严禁 `lib/widgets/` 直接导入 `services/backend_client.dart`、严禁 `lib/models/` 反向依赖上层、严禁出现 `part`/`part of`、严禁照抄 `docs/reference/desktop-jsx/`。
3. **禁止“简化丢弃现有功能”**：不得因为原型精简就删掉 `SettingsPage` 原有的 Token/节点/中继/语言/自动语音/表情包/思考显示/头像时间开关/能力诊断页，或删掉聊天中的 `JumpToLatestButton`、`QuoteBar`、`deleteRound`、`ReasoningPanel`。
4. **禁止“复刻管理面假开关或开放历史篡改”**：不得把《雾笺》旧 Demo 里的 `工具与权限 ↗`（自主唤醒/现实感知/记忆召回/PathAC/MCP/TTS 后端开关）或消息 `编辑/删除正文` 按钮带进 Flutter 代码；不得把后端管理面才有的字段塞进手机端。
5. **禁止“硬编码角色名、裸写文案或假接口硬写死”**：所有文案必须双语同步 `lib/l10n/app_zh.arb` 与 `app_en.arb` 并执行 `flutter gen-l10n`；角色名必须走会话/配置数据；MCP 卡片与 Muse 空间未对接真实后端接口前，仅允许显示诚实的空/未接入状态，不得用写死 JSON 伪造已完成。
6. **禁止“出现丑陋常驻滑动条或跨 SDK 语法”**：列表/横向滚动区不得显示桌面式常驻灰色滚动条轨；严禁引入超过 Flutter 3.32.0 / Dart 3.8 的语法（如 `RadioGroup`）；实机测试严禁卸载或清除正式包 `com.presencekit.mobile`。

### 结构与行数门禁（硬约束）

- 严格遵守 [test/flutter_structure_gate_test.dart](../test/flutter_structure_gate_test.dart)：
  - 任意新增或普通 `.dart` / `.kt` 文件 **不得超过 650 行**（`_genericLineCap = 650`）；
  - `lib/pages/app_shell.dart` **不得超过 650 行**（页面组件拆分到 `lib/pages/shell/` 与 `lib/widgets/`）；
  - 原型里如 `settings_widgets.dart`（`815`）等豁免上限只减不增，建议拆借新组件而非继续往大文件堆代码。

---

## Phase 0：顶栏单入口、左滑层次抽屉与《雾笺》主题底座（纯前端，可立即开工）

### 0.1 《雾笺》主题系统对齐与无常驻滑条规则
- **改动位置**：`lib/models/theme_models.dart`、`lib/controllers/theme_controller.dart`、`lib/widgets/theme_widgets.dart`、`lib/widgets/common_widgets.dart`。
- **要求**：
  - 梳理并固化《雾笺》默认日间（`#faf9f6` / `#82728f`）与夜间（`#24222c` / `#a694b8`）色板 preset，保留原有 `ThemePresetManagerSheet` 自定义预设、字体（含宋体/衬线切换）与聊天背景图（`.wall` 淡雅蒙层）能力。
  - 统一 ScrollBehavior：手机端滚动容器（聊天流、空间网格、生活列表、设置页）禁止展示常驻粗滚动条轨道，仅保留触控回弹与按需微弱指示或完全隐藏。

### 0.2 顶栏与用户个人徽标
- **改动位置**：`lib/widgets/reference_layout_shell.dart`、`lib/widgets/chat/chat_top_bar.dart`、`lib/controllers/personalization_controller.dart`、`lib/widgets/personalization_widgets.dart`。
- **要求**：
  1. **左上角个人徽标**：复用现有 `PersonalizationController`（用户称呼 + 自定义头像字节）。未上传图片时显示用户名字第一个字（无名字回退 `P`），点击直接拉开左滑抽屉。
  2. **角色状态区**：角色头像 + 姓名 + 在线状态小点（去除诸如 `Reality · 私人会话` 之类工程字样）。
  3. **右上角两枚图标严格遵守单入口**：
     - 倒数第二个图标（时钟）：先保留占位与轻交互/空操作，**暂不跳转日历**；
     - **最右上角图标（`◐`）**：点击**直接切换日间/夜间主题**（调用 `themeController.toggleMode()`）；同一屏及抽屉内**不再保留第二个日夜切换开关**。

### 0.3 分层左滑抽屉（替代旧 `YxDrawer` 7 项平铺）
- **改动位置**：`lib/widgets/drawer_widgets.dart`。
- **要求**（视觉层次严格对齐 `PresenceKit_Mobile_v2_Wujian.html`）：
  - 抽屉底色使用柔和次级面色（`paper2`），与内部卡片拉开对比；
  - 顶部：**深藕紫渐变个人名片卡**（个人徽标 + 称呼 + 点击编辑称呼/图片提示）；
  - 中部两张圆角分组卡片：
    - 「沉浸与共玩」：`入梦`（进全屏梦境）、`一起做事`（共读、棋类与 MCP 能力状态）；
    - 「主题与手机端设置」：`阅读外观与主题预设`（字体、背景墙、思考/工具/时间/头像开关，**无重复日夜切换**）、`连接、通知与本机能力`（收拢 `SettingsPage` 全部真实连接、通知中继、设备感知与能力诊断入口）；
  - 底部：安静的圆角连接状态提示条（附提示“策略与模型配置请在管理面板调整”）。

---

## Phase 1：对话页《雾笺》信笺流、对齐输入栏与既有能力完整保真（纯前端）

### 1.1 去气泡信笺流与真实交互保真
- **改动位置**：`lib/widgets/chat_scene.dart`、`lib/widgets/chat/him_message.dart`、`lib/widgets/chat/you_message.dart`、`lib/widgets/chat/chat_message_actions.dart`、`lib/widgets/reasoning_widgets.dart`、`lib/widgets/tool_activity_widgets.dart`、`lib/widgets/chat_artifact_widgets.dart`。
- **要求**：
  - 默认信笺排版：角色消息无外框气泡、自然分段、可选头像与时间；用户消息用左侧 `2px` 藕紫竖线轻量区隔。
  - **完整保留既有交互**：
    - 可折叠「思考过程（`ReasoningPanel`）」与流式「工具活动（`ToolActivityRow`）」；
    - 内嵌 HTML Artifact 卡片支持沙盒预览与全屏（**不展示给用户看的源码 tab/按钮**，需符合安全 CSP 隔离，严禁开放未隔离 JS 执行）、以及「收进空间」触发入口；
    - 长按/操作菜单保留 `复制`、`全选`、`引用回复`、`删除本回合（deleteRound）`、`取消发送`（Outbox 待发消息），**严禁出现本地直接编辑单条消息正文的伪功能**；
    - 保留 `StickerImage` 与 `CanonicalChatImage` 媒体渲染。

### 1.2 上滑回最新消息浮标 + 对齐输入胶囊 + 中途停止生成
- **改动位置**：`lib/widgets/anchored_chat_list.dart`、`lib/widgets/chat/composer.dart`。
- **要求**：
  - **上滑回到最新消息按钮（`JumpToLatestButton`）**：向上滚动离开底部一定距离后，在输入栏右上方平稳浮出圆形向下箭头按钮，点击平滑滚动到底部并自动隐去。
  - **胶囊输入栏像素级垂直对齐**：
    - 单行时图标按钮（`＋`、极简细线矢量麦克风、`↑` 发送键）与输入文本/placeholder 严格水平居中对齐；多行输入时平滑向上撑高并切换底部对齐；
    - **禁止使用系统 emoji 充当麦克风图标**，必须使用统一线宽的矢量图标（`Icons` / 自定义 `CustomPainter` / SVG）；
    - **中途停止生成按钮**：当 `ChatController` 处于生成/流式接收中时，发送圆钮立即切换为停止方块图标（`stopGeneration`），点击立即中止流式回复。
  - **真实 `QuoteBar` 与 `＋` 扩展托盘**：
    - 点击「引用回复」时在胶囊上方展示 `QuoteBar` 引用预览条（含 `×` 取消），不塞进输入框正文；
    - 点击 `＋` 展开紧凑扩展托盘：照片/文件、生活记账拍照、购物助手（美团/淘宝）、锁屏控制等既有手机专属快捷入口。

---

## Phase 2：底栏第 3 Tab「生活（Only Us）」收拢既有私人模块（纯前端）

- **改动位置**：`lib/pages/shell/route_view.dart`、新建 `lib/widgets/life_hub_page.dart`（或放入 `lib/widgets/life_records/`），联动现有 `diary_widgets.dart`、`garden_widgets.dart`、`conversation_calendar_widgets.dart`、`life_records_page.dart`。
- **要求**：
  - 底部 3 Tab 导航固定为：**对话** | **空间** | **生活**（遵循无溢出底栏，不依赖抽屉才能找到日记/花园/日历）。
  - 「生活」页顶部使用 **5 等分固定图标导航**（不横向截断溢出）：`记忆`、`日历`、`记录`、`日记`、`花园`：
    - `记忆`：复用现有只读记忆/情绪状态摘要；若部分纪念日数据无后端对应接口则诚实留空，不造假卡片；
    - `日历`：直接挂载现有 `ConversationCalendarPage`；
    - `记录`：直接挂载现有 `LifeRecordsPage`（含拍照记消费/饮食）；
    - `日记`：升级 `DiaryPage` 为《雾笺》信纸排版；
    - `花园`：升级 `GardenPage` 为插画场景底图 + 五个情绪花圃只读卡片。

---

## Phase 3：「一起做事」MCP 可视化卡片 + 全屏独立「梦境」去噪重构

### 3.1 「一起做事」与 MCP 状态卡片
- **改动位置**：`lib/widgets/activity_widgets.dart` + 新增 `lib/controllers/capability_status_controller.dart`（或扩展现有能力控制器）。
- **要求**：
  - 保留既有阅读、五子棋、国际象棋完整对局逻辑；
  - 新增 **「已连接的外部能力（MCP）」2 列卡片网格**（亮起 = 已连接，灰暗虚线 = 未启动，纯只读展示）；
  - **强依赖后端契约**：必须请求后端非 admin 只读接口 `GET /capabilities/mcp`（与桌面工单 Phase 2.2 同源，由 `BackendClient` 经 `lib/services/api/` 封装）。后端端点未部署/404 时优雅降级为不展示或空态提示，**严禁请求 `admin-only` 的 `/settings/mcp`，严禁硬编码假连接态**。

### 3.2 「梦境（DreamPage）」全屏沉浸去噪与偏好整合
- **改动位置**：`lib/widgets/dream_widgets.dart`、`lib/widgets/dream_scene.dart`、`lib/widgets/dream_appearance_settings.dart`。
- **要求**：
  - 从左滑抽屉「入梦」进入全屏独立 `DreamPage`，保留现有 `DreamController` 全套状态机、`DreamFlowSurface` 与安全醒来机制；
  - **清除一切工程/测试描述文字**，顶部只留场景标题与「⚙ 梦境设置」「醒来 ✕」；
  - **模式切换收进梦境设置**：不把「纯文字 / 沉浸表演 / 3D」选择器直接摆在梦境舞台上，放入梦境设置 Sheet 中（ alongside 现有的梦境主题管理、世界/预设、世界书与破限开关）。

---

## Phase 4：「创作空间（Muse 轻量版）」与全套设置页面对齐

### 4.1 「创作空间」2 列总览网格 + 详情下钻（对接后端正式接口）
- **后端前置契约**（与桌面工单 Phase 3A 同源）：依赖后端 `GET/POST/PATCH /spaces`、`/spaces/{id}/items`、`/studio/library`（按 `owner + char_id` 隔离），全部网络请求必须写在 `lib/services/api/` 下并通过专用 `StudioController` 驱动，**UI 层严禁触碰 `BackendClient`**。
- **前端结构**（严禁使用易溢出的横向胶囊条！）：
  - 新建 `lib/widgets/studio/`：
    - `studio_hub_page.dart`：顶部分段切换（「全部空间」/「全部产物」）+ 搜索框 + `＋ 新建空间` + **2 列可无限扩展的空间卡片网格**；
    - `studio_space_detail_page.dart`：点进空间卡片后的单页详情（左上角 `←` 返回总览），支持在手机上轻量共创（如「共同记账本」直接记一笔、勾选清单、以及全屏安全沙盒预览角色做的 HTML 交互网页）。
  - **WebView / HTML 沙盒安全红线**：若在手机内嵌展示角色产出的交互 HTML，必须沿用严格禁用外链、禁用特权 Bridge、带明确 CSP 隔离策略的渲染方案，严禁注入任何 JS Bridge 通道。

### 4.2 完整保留并美化设置与能力诊断页
- 对照现行 `lib/widgets/settings_widgets.dart` 与 `lib/widgets/capability/`，在新的分组圆角卡片风格下完整保留：
  1. **阅读外观与主题预设**（抽屉入口）：主题预设管理、宋体阅读、背景墙与自定义图、显示思考过程、显示工具活动、显示消息时间、显示角色头像；
  2. **连接、通知与本机能力**（抽屉入口）：后端节点地址、Token 凭据、当前角色与状态、中/英语言、后台通知与 `ntfy` 中继配置、自动播放语音、表情包开关、设备感知与控制（锁屏/无障碍）、能力检查与保活诊断全屏页（含厂商电池优化指南）。

---

## 验收命令清单（每阶段必跑并如实记录）

```powershell
$env:DART_SUPPRESS_ANALYTICS='true'
$env:APPDATA="$PWD\.tool-home"
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
# 若改动 android/ 原生层或检查 Android 单测：
Push-Location android; .\gradlew.bat :app:testDevDebugUnitTest --console=plain; Pop-Location
# 真机 / Dev 包安装（严禁卸载正式包 com.presencekit.mobile）：
flutter build apk --debug --flavor dev
```

- **最终视觉与防偷懒核对**：
  - [ ] 聊天、空间、生活及抽屉无任何笨重常驻灰滑动条；
  - [ ] 最右上角直接切换日夜且全屏无重复入口，时钟槽位保持未跳转预留；
  - [ ] 输入框垂直居中对齐、使用细线矢量麦克风、生成中切换为 `■` 停止按钮、上滑出现回到底部小浮标；
  - [ ] 空间采用 2 列可搜索网格，无横向溢出胶囊栏；
  - [ ] 原 `SettingsPage`、`JumpToLatestButton`、`QuoteBar`、`deleteRound`、`ReasoningPanel`、`capability_sheet`、`lifeRecords`、`conversationCalendar`、`diary`、`garden`、`activity` 全部健在；
  - [ ] `flutter_structure_gate_test.dart` 全绿通过，无超过 650 行的新文件。
