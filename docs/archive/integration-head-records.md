# docs/backend/integration.md 头部施工/验收记录（归档）

> 2026-12-02 文档轻修：以下内容原位于 `docs/backend/integration.md` 的现行正文标题之前，整段移入此处保留；现行正文见 [docs/backend/integration.md](../backend/integration.md)。正文文字逐字未改。

---

## T4 Session 切断（2026-11-24，partial）

2026-11-26 T4.1：录音开始由 ProfileAppearanceController 的正式 grant/epoch 冻结
owner、角色、Session、连接；录音、转写提交和缓存取出均检验同一归属。旧异步响应不能覆盖新录音，
角色/授权失效由现有所有者清理。sendChat 不再隐式取缓存；ChatController 在原 durable outbox
入队前按相同冻结身份取一次，持久回执字段和未知结果/手动重试/request_id 语义不变。
HTTP、scope、共享 poll/ACK、数据布局、设置和后台权限不变，没有迁移或清空队列。
两项旧实现失败已复现，完整 Flutter 495 passed、analyze 无问题；本修补尚未部署或正式发布。

后端相关 Reality 请求强制要求 `X-Presence-Session`。手机沿用既有 grant 传递；
转写新增必填 `sessionId`，换角色或连接后忽略旧转写结果。会话过期/未知时停止当前调用，
不再自动重绑重发；显式重新绑定才能恢复。poll/ACK 的 owner 共享游标不变。
本地 134 项定向回归与静态分析通过；真机对话、录音和生命周期未验收。

2026-11-26：PR #21 已合并，结构补丁未提高 1499 行门禁；此前完整 Flutter 479 passed、
analyze 与 dev APK 构建通过。main `07033f5916a8a7b31d4ef09ac83763f10c8da32d` 的
[Flutter/native CI](https://github.com/cicikat/PresenceKit-mobile/actions/runs/45744803953) 与
[Android instrumented](https://github.com/cicikat/PresenceKit-mobile/actions/runs/45744804032) 通过。
本轮 ADB 无设备，真机十项均 NOT RUN；未安装本轮 dev 包、未正式发布。
最新固定 SHA matrix 与逐项合同见后端 `docs/refactors/t4-02-final-acceptance.md`；
compatible 不代表整体验收 verified。用户默认合并规则覆盖旧待绿灯/设备/审查门禁。

## 第一轮手机环境主动行为（current / observe）

R4投递回执补强：`/mobile/ack` 仍用chat scope与ack_seq，成功响应不变。
后端先保存匹配owner/char/message ID的Autonomy持久收件回执再删队列；
任一持久化失败明确503（mobile_ack_persistence_unavailable），保留信封供ACK重试。
手机既有持久inbox→ACK→精确本地确认、相同ID去重继续有效，ACK不表示用户已读。
无新手机字段、设置、权限或生成重试；真机/生产端到端仍未验证。

GET/PATCH /sensor/ambient/policy 使用 mobile profile 与同token Reality session。
读需 state.read+chat，写需 persona+sensor.write+chat；只写 enabled/light/motion/usage 布尔值。
返回 char_id/configured/effective/reason_codes/source_status；授权默认关闭，独立于采集授权。
DeviceController 绑定token、节点、角色和generation，拒绝角色切换期间的迟到响应/写入；
服务端拒绝过期session后下次重建，不自动重发配置写入。
设置页可编辑、能力页只读；后端决定DND/预算/冷却及是否发言。旧后端404时显示可重试错误。
后台以现有会话发送三项 unavailable，不新开采样任务；离线时由120秒TTL兜底。
原聊天poll/ACK与消息身份不变，桌面无新消费者。真机/生产端到端尚未验证。

## 手机 #57 失败后刷新与等待反馈（2026-11-15）

消息成功写入本地发送队列即显示既有三点等待；这不表示服务端已执行。初始同步、刷新、会话准备及前一请求仍可使真实发出延后，保留串行、鉴权及一分钟未发出期限。取消、到期和等待超时会收束反馈。

刷新/重启时不再重建 blocked、retryableFailed、expired、cancelled、skipped 的本机用户气泡；原状态/请求身份仍在现有本地投递诊断中，供精确结果核对，排除活动容量。只按相同 request_id 隐藏无回复历史，晚到已确认角色回复照常呈现；sending/outcomeUnknown 不当作确定未发送删除。后端未删历史，无新接口、权限、持久字段或设置。

## 手机 #55 未发送消息期限与取消（2026-11-15）

本机 queued 从 queued_at（旧快照回退 created_at）起满一分钟转 expired，长按取消转 cancelled；两者保留失败气泡及载荷，但退出自动发送和100条有效队列容量。已派发等待回复不受此期限影响。重启先清过期项，手动重试刷新排队时间；取消和派发原子互斥。无 mobile wire、后端设置或桌面功能变更，复用本机投递详情观察。完整三面检查、兼容和64MiB存储边界见 [#55说明](../mobile/chat-queue-deadline-55.md)。

## 手机发送恢复修订（2026-11-15，#54）

手机 Outbox v1 不变；失败/未知条目留存对账，后续 queued 按序继续。单次本机发送期限120秒；超时不代表后端取消，未知不自动重发。HTTP 迟到结果、WS/poll/history 继续按原 scoped request_id 去重；鉴权、session、mobile wire、ACK/cursor/TTL、后台通知不变。人工查询只补读现有消息，未接入 mobile request 状态端点。此规则覆盖旧文档中“未知阻塞后续”和“未知请求由用户同ID重发”的描述；只有明确可重试失败复用原ID/载荷。管理面、桌面无新设置。详见 [恢复边界](../mobile/chat-queue-recovery-54.md)。

## 手机 #52 接入取证（2026-11-15，open / observe）

本地恢复最多120秒等待动画，不作为后端running证据，不新增wire字段/接口。生产现有HTTPS入口的匿名/mobile/poll与/mobile/realtime为401；/ws/mobile公网及loopback匿名Upgrade均404，不能仅修反代或复用desktop端点。未改生产配置。免VPN真实网络和scoped运行态恢复未完成；[分层证据及配置/回滚计划](../mobile/chat-follow-wait-direct-52.md)。

## 手机 #50 执行状态依赖（2026-11-14，open）

本轮未改后端运行代码或 mobile wire。手机保留未知请求，不以 HTTP 在途或 WS ready 推断 running；手动检查使用现有只读补读。后端 `/desktop/chat/requests/{request_id}` 是桌面合同，手机未调用。建议独立手机只读 scoped 查询的鉴权、枚举、过期及兼容降级见 [#50 报告](../mobile/chat-reliability-50.md)；接口未实现，不声称三点恢复完成。本机 skipped/status_code 仅改变私有 Outbox 观察与明确解堵，不改 inbox ACK、TTL 或最终投影。

## 手机前台实时连接 R2（2026-10-25，工单43）

本地接入独立 `/ws/mobile`：Bearer、X-Presence-Session、随机 X-Presence-Client；服务端按现有 chat 权限与会话固定owner/char/domain，逐帧复核，ready/final/ping/pong。当前固定 final_only，持久成功后 msg_id=turn_id；从不把桌面临时stream id或chunk序号当最终身份。既有POST生成链与全局ACK不变，WS不ACK。

GET `/mobile/realtime` 返回 enabled/mode/protocol；后端管理面 GET/PUT `/settings/clients` 独立热开关，默认true，关闭即HTTP。GET `/mobile/history`（memory.read + session）每页最多50，before/history_index仅历史页索引，不是投递seq；chat-log按日懒加载补齐稳定request_id、正文/display_text/artifacts。原媒体鉴权/不可用规则保留。POST `/mobile/realtime/metric`（chat）只传kind+整数，无正文/身份；state.read `/observability/mobile-realtime` 汇总。reply_apply_ms只是发送到transcript应用，真实屏幕/网络延迟仍observe。

取消升级真实关闭资源；后台断WS，前台重新鉴权及HTTP补收。生成/持久化失败没有成功final，HTTP critical_written=false转不确定结果；保留原request_id对账，不自动重发。旧服务端/关WS/握手失败沿原HTTP收发和通知。详细合同见后端 docs/mobile-realtime-r2.md 与本仓[协议](../protocols/mobile-channel.md)。未部署、未安装或正式发布。

## 2026-10-24 R0/R1 完整消息交接

前台收件统一8秒打开阶段/总期限、取消与receive epoch，连续wait=25/limit=50补拉；原生网络epoch只负责恢复信号。所有poll信封先写原pending inbox再服务端ACK。新增settings `peekPendingMobileEnvelopes`（非删除）与 `ackPendingMobileEnvelopes`（origin/owner/charId下精确id+seq），legacy consume保留；新完整metadata不主动执行行为。既有getBackgroundPollStatus继续只读数量/上限，无新服务端真值或开关。后台回源失败保留signal并1秒起、上限30秒退避；网络恢复即补拉，15分钟alarm保留为系统补偿。完整字段/三面/未验收边界见 [可靠消息收件](../mobile/reliable-message-delivery.md)。

## 2026-10-24 网络请求期限（工单42 R0a）

BackendClient的JSON、媒体/产物、上传、语音转写、阅读上传统一使用请求预算：打开请求阶段最多8秒，整个操作以原各接口timeout作为总期限（聊天120秒、上传180秒、普通HTTP20秒，poll为wait+10）；超时关闭该请求独占的HttpClient，涵盖CONNECT/响应头/正文等待。取消仅作用于mobile poll/activate/ack，不取消发送、不重跑未知结果、不强制绕VPN。未新增后端字段/开关/落盘状态；桌面和管理面无同步配置要求，后端ACK修复单独联动。真实V2Ray路径和手机验收仍open。

工单 288：角色动作使用默认开放的工具权限，不再有 safe/danger 模式、聊天二次确认、手机起手/锁屏二次确认或敏感页面确认状态。phone_control/step 状态为 continue/done/refused；refused 表示连接/参数/任务失败。用户可手动关闭角色工具与 Android 系统权限；步数、取消、鉴权和真实设备依赖保持有效。被动屏幕观测仍使用其独立隐私过滤。

工单 288 C2：health_state（生理期、睡眠、传感器与 HDS）按 uid+char_id 保存。设备输入缺省归属接收时的当前角色；prompt、工具和主动心率链使用本轮角色。旧同角色 profile 可导入；旧 global 健康账本只经 migrate_character_user_facts.py --artifact health_state 显式归属，默认 dry-run，不覆盖目标且保留原件。GET/PUT/DELETE /period 可传 char_id，省略时使用当前角色。共享连接、鉴权与运行日志不属于角色记忆。

# 工单 288：移除模式诊断

后端已删除 `/system/meta-mode`。能力检查不再请求或展示 safe/danger 模式；角色工具默认开放，用户可在后端管理面手动调整权限。真实依赖与连接检查继续生效。

## 聊天交接根因修复（2026-10-08）

280 长文档：现有 `/upload/ingest`、Bearer/chat scope 和 media_refs 不变。后端保存 TXT/MD/DOCX 完整解析正文，角色可分页回读并用分块概要/进度接续。422 的既有 `{code,message}` 新增 `document_text_too_large`（解析正文超过50万字符）与 `document_archive_failed`；不把保存失败当成功。旧 DOC 请转换为 DOCX。手机无新设置/权限/通知或poll/ack字段，真实上传与模型效果仍 observe。

工单 27 / 后端 271：历史 plain/display 与 HTTP/poll 使用同份 ledger 显示正文；刷新保留失败状态及原请求，assistant 成功证据优先于迟到 HTTP 错误；前台周期交接 native pending 并补偿 poll。Android 去掉固定 30 分钟冷却，重连立即补拉、有界分页排空；pending 500 条且满载拒绝 ack，不静默淘汰。既有 getBackgroundPollStatus 新增可选 pendingCount/pendingLimit，能力检查只读展示；AppSettingsStore、PlatformSettingsChannel 和 MainActivity 同步。旧测试模式方法/偏好仅兼容。详见 [根因复查](../mobile/chat-handoff-2026-10-08.md)。真机/Doze/真实模型仍 observe，consume 崩溃窗口与后台产物元数据仍 open。
## 引用精确锚点（F6）

桌面/手机 reply_to 新增可选 message_id，由已绑定 turn_id 与 user/assistant 作者组成。后端核验作者、原文和完整带时区时间；旧 text+ts 标为未经核验，不能精确展开。角色工具 read_message_context 可查上/下最多10条保留现实消息；遗忘、跨角色或不存在的锚点不可用。分段气泡引用整条原始消息。构建/回归不代表真实设备或模型验收。

## 聊天恢复与工具时序（2026-10-07）

chat-log entries 可返回 ts（assistant/tool epoch）和 user_ts；缺失保留 legacy 分钟级顺序。request_id 从同 owner/char completed receipt 或已绑定工具 trace 投影，仍受原有保留期限制。tool_activity 增加可选 turn_id/request_id，真实执行上下文关联，不猜相邻消息。后端重绑同 token/owner/char/domain 的 grant 继续复用逻辑请求回执；原端点、鉴权、ack/TTL 不变。详情见 [完整性修复](../mobile/chat-integrity-2026-10-07.md)。
