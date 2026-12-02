# docs/mobile/flutter-structure.md 头部施工/验收记录（归档）

> 2026-12-02 文档轻修：以下内容原位于 `docs/mobile/flutter-structure.md` 的现行正文标题之前，整段移入此处保留；现行正文见 [docs/mobile/flutter-structure.md](../mobile/flutter-structure.md)。正文文字逐字未改。

---

## 工单59 冷启动恢复中间帧（2026-11-15）

第一轮 F3：PhoneAmbientSettings 管理独立后端授权；CapabilitySheet 控制页可编辑、
观察页只读，AppShell 仅注入回调。DeviceController 复用 Reality session、检查
token/节点/角色/generation，后台仅尽力清除事实，不新增采集计时器或持久状态。
BackendClient 封装 policy HTTP；失败不把开关当作已保存。见工单62与 backend/integration.md。

第一轮 F2：AnimatedRevealText 完成后将 Markdown 助手正文交给 AssistantMarkdown，
逐字期间保留既有安全文本；Dream 复用该入口。代码、列表、表格和引用在 live/poll/history
分段时保持完整。远程 Markdown 图片只显示替代文字，外链仅允许显式无凭据 HTTP(S)，
hl/big/sm 与代码字面量分别处理。原文、选择/复制、消息身份、贴纸和发送队列不变。
无新后端开关/权限/落盘状态；工单61记录验证和真实设备缺口。

58稳定帧验收未覆盖历史加载前：本机unknown曾先被render到空聊天，再由历史刷新替换。现旧unknown只恢复到投递详情，相关无回复历史回声不进主聊天；真实回复照常对账。同一会话新发送的失败/未知反馈、有效排队和诊断跳过/删除保留。无新增持久字段或mobile wire，见[工单59](../../cc-tasks/59-cold-start-outbox-flash.md)。

## 工单58 升级后旧消息残留（2026-11-15）

历史消费在清除writer尾注前识别无request_id/turn_id、无回复/媒体/工具的旧user-only块，不再将它作为正常用户气泡加载。本机unknown仍保留诊断和迟到对账；刷新时按原创建时间插入已有历史，避免旧消息排到最新回复后面。未删除服务端历史、未自动补发；无协议/权限/落盘schema变更。取证、红绿测试和三面检查见 [工单58](../../cc-tasks/58-stale-unsent-history.md)。

## 工单56 聊天恢复与正文清理（2026-11-15）

气泡不显示投递说明和旋转补读按钮，失败保留红色感叹号与既有队列操作。历史消费仅清理末尾 writer footer，结构化关联键不变。桌面流失败正文和后端投递行为、回归与未验收边界见 [交付记录](../mobile/chat-recovery-stream-56.md)。

## 手机 #55 未发送消息期限与取消（2026-11-15）

本机 queued 从 queued_at（旧快照回退 created_at）起满一分钟转 expired，长按取消转 cancelled；两者保留失败气泡及载荷，但退出自动发送和100条有效队列容量。已派发等待回复不受此期限影响。重启先清过期项，手动重试刷新排队时间；取消和派发原子互斥。无 mobile wire、后端设置或桌面功能变更，复用本机投递详情观察。完整三面检查、兼容和64MiB存储边界见 [#55说明](../mobile/chat-queue-deadline-55.md)。

## 手机 #54 发送队列与恢复（2026-11-15，current / open / observe）

current：本机按顺序发送 queued 条目，保留失败/未知原记录但不再阻挡后续。每次尝试最多等待120秒，释放本机发送槽，原请求不自动重发；迟到 HTTP 成功及既有 WS/poll/history 仍按 scoped request_id 对账。失败消息旁可直接重试；未知显示查询回复入口；413/422 等需改载荷的消息打开处理方式，不展示无效重试。复用 Outbox v1 状态与投递详情，不新增开关、权限、持久字段或 wire 字段。

三面闭环：管理面继续拥有后端能力/effective/执行真值，无新配置；桌面不消费本机发送调度，无需同步设置；手机输入→原子落盘→scoped chat/upload→HTTP/WS/poll/history→消息展示保持原 ID、载荷、鉴权和回执去重。poll/ACK/cursor/TTL、通知、原生服务、草稿、引用及附件路径保留。普通请求仍串行；超时仅结束本机等待，不是取消远端执行，也不保证未知请求与后续请求的远端完成顺序。

open：手机仍缺安全 scoped 只读请求状态端点；查询只是补读已有消息，不能保证查到 running/failed，也不能把未知请求重新执行作为恢复手段。本机未完成条目仍受既有100条/64MiB容量限制，需要用户在详情处理长期遗留条目。observe：真实手机弱网、后台/杀进程、旧包升级与真实后端往返尚未验收。施工与测试证据见 [工单54](../../cc-tasks/54-chat-queue-recovery.md)。

## 手机 #53 发送失败重试（2026-11-15）

`YouMessage` 在失败消息旁显示红色感叹号，48px 点击区域，双语 tooltip；点击直接调用 `ChatController.retryMessage`，原失败文字仍打开投递详情。沿用 Outbox 原 request_id、文字/引用/附件快照与串行发送，不修改输入框草稿。成功后由既有状态收束隐藏图标。结果未知仍保留补读规则，不标成明确发送失败。

65 项定向回归通过（聊天交互、主题、恢复/附件、本地化），包含失败图标回调、成功/未知无图标、各布局、重复点击及原请求去重；`flutter analyze --no-pub` 零问题。真机触摸与真实网络未验收。无跨端影响：无新增接口、状态、权限、配置或 Android 后台变更。工单见 [53](../../cc-tasks/53-chat-failed-retry.md)。

## 手机 #52 跟随与等待（2026-11-15）

ChatScrollController合并布局跟随任务并用意图代际隔离旧回调；AnchoredChatList只将真实手势及惯性识别为阅读意图，保留真实消息锚点。ChatController发送显式follow，独立维护最多120秒的本地请求等待，复用原typing投影和uncertain详情。暂停/换scope/dispose收束，不从HTTP/WS推断远端running；AppShell无新增领域状态。跨端契约无变更，后端只读running和真实直连仍open；[证据与边界](../mobile/chat-follow-wait-direct-52.md)。

## 手机 #51 顶栏与组件对齐（2026-11-14）

五种聊天顶栏共用 `ChatConnectionAvatar`（内部复用 `YxAvatar`），从既有 mobileActive/mobileError 派生红绿点，点击头像进入投递详情。感知观察/编辑分别复用 CapabilityRow/SettingsRow；EdgeRefresh 接页面 palette。AppShell 仅传状态与回调；纯 UI，无跨端影响。[截图、连接语义与验收](../mobile/ui-regression-51.md)。

## 手机 #49 感知设置（2026-11-14）

AmbientPermissions 管理短期读取代际、错误与返回刷新，能力观察模式只读；ScreenObservationSettings 管理可取消读取期限、真实无障碍授权及失败重试。复用既有通道，不新增AppShell领域状态、后端真值或持久字段；[验收与open边界](../mobile/device-permissions-relay-49.md)。

## 手机 #50 聊天恢复与视口（2026-11-14）

ChatScrollController + AnchoredChatList 统一真实消息坐标与用户跟随意图，替代全列表高度差补偿；ChatDeliveryDetails 承接本机队列与连接操作。原 ID/载荷快照、scope、ACK 链保留；显式 skipped 和 HTTP 原因由既有 Outbox 存储/详情观测。AppShell 无新增领域状态。后端 running 证据仍 open，不能以 HTTP/WS 假造三点；[根因、依赖与三面闭环](../mobile/chat-reliability-50.md)。

## R2 手机实时订阅（工单43）

新领域控制器 `lib/controllers/mobile_realtime_controller.dart` 管理前台WS、连接代际、有限心跳/带抖动退避和HTTP历史补收；`lib/services/mobile_realtime_socket.dart` 持有升级/socket资源。BackendClient仍统一鉴权、可信origin与HTTP预算；取消只影响收件，不误伤发送。ChatController只组合订阅、复用原逐段协调器和失败/不确定状态；AppShell无新增Timer或领域状态。传输默认final_only，业务真值仍在后端。

本次无新增Flutter可见文案或布局，无新增l10n key；沿原消息样式与错误本地化。新增控制面只在后端管理面，桌面与Android原生无代码变动。验收范围见工单43。

## 2026-10-24 连续收件与网络恢复（工单42 R0b/R1a）

前台改为单任务连续HTTP长轮询（wait=25、limit=50），每次成功后100ms让出事件循环即补下一页；异常按1/2/4/8/16秒退避，避免空响应忙循环。history hydration并行，不再挡住首次收件。暂停/恢复、身份变化和网络变化取消旧收件，receive epoch隔离迟到回包和finally，不影响发送request_id。

原生 `presence_mobile/network` EventChannel只发送递增epoch，默认网络可用/丢失/路由变化150ms合并；由独立MobileNetworkObserver与NetworkStatusService接入ChatController，AppShell不增加领域状态。复用已有ACCESS_NETWORK_STATE，不变更权限、VPN路由或后端配置。48项Flutter相关回归与原生网络观察生命周期1项通过；真实V2Ray/设备切网仍待验收。

## 微信 CSS 来源校准（2026-10-11）

微信布局当前以外部参考项目 commit `ab5e62c084b25f947388f884334f4afe07691f54` 的单聊 CSS 为尺寸/配色来源，替代工单34/35中头像48px等先前截图估值。仅作Flutter视觉映射，不引入其JS、消息文件、手机外框或动画。视口基准308px，`messengerCssPixels`统一换算；正文13 CSS px×视口比例×正文字号/16，标题13 CSS px×视口比例×界面字号缩放。完整表格与截图补齐项见 [messenger-visual-reference.md](../mobile/messenger-visual-reference.md)，验证见工单36。无跨端影响；现有消息/时间/引用业务逻辑不变。

## 微信输入引用栏与字号（2026-10-11）

`Composer.replyPreview` 仅在 messenger 使用，将待发送引用放到输入框下方；`MessengerReplyPreview` 复用真实回复目标与取消回调。`YxAvatar.transparentFrame` 仅由 messenger 开启，背景透明且无描边；图片自身内容不被改写。正文/输入从默认20px缩至16px，引用14px、标题17px、时间12px。

自行调整入口：设置 → 外观与显示 → 正文字号（14–20，影响消息和输入）；界面字号（12–24，影响标题/引用/时间等界面文字）。只改微信布局的代码参数集中在 `lib/widgets/conversation_presentation.dart`：`messengerBodyFontFactor` 默认1.0；`messengerQuoteFontSize` 14；`messengerHeaderFontSize` 17；`messengerTimeFontSize` 12。正文跟随 `prefs.fontSize`，不再叠加界面缩放。其他布局与10分钟时间规则不变。无跨端影响，工单35记录验收。

## 微信布局参考校准（2026-10-11）

仅 `DailyLayout.messenger` 调整：背景 #111111/#EDEDED、接收气泡 #2A2A2A/#FFFFFF、发送气泡 #38B477/#95EC69；保留气泡透明度偏好，实际合成色随偏好变化。48px 方头像、14px 两侧留白、约 68.5% 屏宽上限、气泡尖角与无衬线正文。时间移至消息流中央，相邻聊天消息至少间隔十分钟再显示日期＋时间，原时间显示开关仍生效。MessengerQuote 在正文下方独立显示灰色引用条，只展示有证据的作者；旧引用缺少作者时不猜测。输入栏使用既有录音、附件、草稿与发送回调，表情菜单只插入草稿；没有新增业务接口或持久状态。日夜切换、真实角色与头像所有权不变。无跨端影响。

验证及真机 open 项见 `../../cc-tasks/34-messenger-reference.md`。

## 梦境流体外观（2026-10-11）

`DreamAppearanceController` 管理本机流体预设并由 `ThemeController` 的既有 JSON 串行持久化；`DreamFlowSurface`/`DreamFlowGlass` 提供组件级 GPU 渲染和生命周期，`dream_flow_chrome.dart` 提供两种界面排版。梦境业务、文字 prefs 和图片所有权不变。新预览/编辑入口取代原梦境 UI 分组；日夜主题子窗口关闭返回父设置。详见 [梦境流体外观](../mobile/dream-flow-appearance.md)。真机验收 observe。

## 主题、引用与使用情况（2026-10-10）

`chat_history_display.dart` 仅在显示层恢复既有规范引用信封；用户历史正文不再经助手分段器。`inline_display.dart` 与 `InlineDisplayText` 统一即时/历史、引用、逐字显示和复制选择的常见 HTML 文本样式及实体，不执行脚本或外部资源。非经典布局的引用、预览与等待状态使用自身外观，不继承经典灰底竖线。

`ThemeController` 将旧 noir 本机偏好及配色槽迁入 reverie 日夜槽，主题选择只显示「黑粉梦核」。月亮/太阳、微信省略号及梦核爱心共用既有日夜切换；梦境入口改用云图标。书信第四栏进入现有 conversation calendar，`LetterUsageSummary` 提供信纸页眉、邮票与真实连续天数，统计和覆盖语义仍由现有 calendar controller 拥有。

本次无后端协议、权限或桌面影响；验收与设备边界见 [施工单](../../cc-tasks/2026-10-10-chat-theme-history-render.md)。
## 聊天完整性（2026-10-07）

请求、绑定、交接、分段合并与工具历史责任边界见 [聊天完整性修复](../mobile/chat-integrity-2026-10-07.md)。组合根未增加领域状态；未引入新持久状态库、开关或权限。
