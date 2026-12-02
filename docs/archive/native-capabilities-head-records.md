# docs/android/native-capabilities.md 头部施工/验收记录（归档）

> 2026-12-02 文档轻修：以下内容原位于 `docs/android/native-capabilities.md` 的现行正文标题之前，整段移入此处保留；现行正文见 [docs/android/native-capabilities.md](../android/native-capabilities.md)。正文文字逐字未改。

---

## 手机 #49 常驻通知去重（2026-11-14）

第一轮 F3：AmbientSensors.sample 在锁屏或非交互屏幕时返回 unavailable，
不上传测量/使用详情；保持前台采样与本机包名归类，仅上传匿名 games/media 聚合。
独立后端主动授权由 Flutter 设置提供，不代替 Usage Access；后台尽力清除旧事实。
Robolectric 锁屏失败先行，修复后 AmbientSensorsTest 两项通过；真实功耗/锁屏/ROM仍待验收。
Android UsageStats 的授权与锁定限制参见
[官方文档](https://developer.android.com/reference/android/app/usage/UsageStatsManager)。

MobileNotificationService 对最后成功渲染文字串行去重，重复start不重置为等待状态，销毁后不接受迟到更新；短断线沿既有60秒宽限，持续不可用仍展示fallback。真实消息频道、FCM/SSE所有权、poll/inbox/ACK及权限不变。系统设置感知入口明确、失败可重试；屏幕观察读取实际无障碍授权并随恢复刷新。Android相关19项、Flutter全量416项通过，真机NOT RUN；逐项后端effective/最近上报观测仍open。详见 [#49报告](../mobile/device-permissions-relay-49.md)。

## 2026-10-24 R0/R1 完整消息交接

前台收件统一8秒打开阶段/总期限、取消与receive epoch，连续wait=25/limit=50补拉；原生网络epoch只负责恢复信号。所有poll信封先写原pending inbox再服务端ACK。新增settings `peekPendingMobileEnvelopes`（非删除）与 `ackPendingMobileEnvelopes`（origin/owner/charId下精确id+seq），legacy consume保留；新完整metadata不主动执行行为。既有getBackgroundPollStatus继续只读数量/上限，无新服务端真值或开关。后台回源失败保留signal并1秒起、上限30秒退避；网络恢复即补拉，15分钟alarm保留为系统补偿。完整字段/三面/未验收边界见 [可靠消息收件](../mobile/reliable-message-delivery.md)。

## 2026-10-24 连续收件与网络恢复（工单42 R0b/R1a）

前台改为单任务连续HTTP长轮询（wait=25、limit=50），每次成功后100ms让出事件循环即补下一页；异常按1/2/4/8/16秒退避，避免空响应忙循环。history hydration并行，不再挡住首次收件。暂停/恢复、身份变化和网络变化取消旧收件，receive epoch隔离迟到回包和finally，不影响发送request_id。

原生 `presence_mobile/network` EventChannel只发送递增epoch，默认网络可用/丢失/路由变化150ms合并；由独立MobileNetworkObserver与NetworkStatusService接入ChatController，AppShell不增加领域状态。复用已有ACCESS_NETWORK_STATE，不变更权限、VPN路由或后端配置。48项Flutter相关回归与原生网络观察生命周期1项通过；真实V2Ray/设备切网仍待验收。

工单 288：角色动作使用默认开放的工具权限，不再有 safe/danger 模式、聊天二次确认、手机起手/锁屏二次确认或敏感页面确认状态。phone_control/step 状态为 continue/done/refused；refused 表示连接/参数/任务失败。用户可手动关闭角色工具与 Android 系统权限；步数、取消、鉴权和真实设备依赖保持有效。被动屏幕观测仍使用其独立隐私过滤。

## 梦境外观预设（2026-10-11）

既有 getCustomThemePalette/setCustomThemePalette 继续读写不透明主题 JSON，新增可选 dreamAppearance v1 不增加权限或业务 API；Android 使用 commit 确认主题落盘，失败返回 theme_save_failed。AppSettingsStore 的 reportFailure 与 SettingsStore 同步，新梦境预设失败保留原选用；getCustomThemePalette 与外观编辑器可只读查看保存内容。旧图片/字体/外观 prefs 保留。真机重启恢复/GPU/键盘验收 observe，详见 mobile/dream-flow-appearance.md。

## 聊天交接根因修复（2026-10-08）

工单 27 / 后端 271：历史 plain/display 与 HTTP/poll 使用同份 ledger 显示正文；刷新保留失败状态及原请求，assistant 成功证据优先于迟到 HTTP 错误；前台周期交接 native pending 并补偿 poll。Android 去掉固定 30 分钟冷却，重连立即补拉、有界分页排空；pending 500 条且满载拒绝 ack，不静默淘汰。既有 getBackgroundPollStatus 新增可选 pendingCount/pendingLimit，能力检查只读展示；AppSettingsStore、PlatformSettingsChannel 和 MainActivity 同步。旧测试模式方法/偏好仅兼容。详见 [根因复查](../mobile/chat-handoff-2026-10-08.md)。真机/Doze/真实模型仍 observe，consume 崩溃窗口与后台产物元数据仍 open。
## Pending 回放关联（2026-10-07）

MobileDeliveryStateStore.PendingEnvelope 保留可选 request_id 到本机 JSON 和 MethodChannel map；Flutter 据此确认原发送。native seen 仍用于通知防重，页面回放按展示身份独立对账。无新增权限、服务或设置，legacy 无字段兼容。消费后杀进程的原子交接、产物与表情完整恢复仍 open，见 [完整性修复](../mobile/chat-integrity-2026-10-07.md)。
