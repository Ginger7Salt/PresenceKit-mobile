# docs/protocols/mobile-channel.md 头部施工/验收记录（归档）

> 2026-12-02 文档轻修：以下内容原位于 `docs/protocols/mobile-channel.md` 的现行正文标题之前，整段移入此处保留；现行正文见 [docs/protocols/mobile-channel.md](../protocols/mobile-channel.md)。正文文字逐字未改。

---

## T4 Session 拒绝语义（2026-11-24，partial）

T4.1（2026-11-26）仅收紧本机录音与回执缓存生命周期，不改 wire 字段：仍发送既有
audio_perception_id、Session Header 与 request_id。客户端 scope 是既有 grant/epoch 的值快照，
不新增服务端字段；同 owner/角色的新 grant 不成为新的后端持久业务主键。已入 outbox 的回执随
原角色/请求身份继续对账，不自动改绑或重放；普通文字和 owner 共享 poll/ACK 不受影响。

Reality chat/upload/history/media/artifact/transcribe 使用同一服务端 grant。
缺失 Session Header：422 `session_scope_required`；未知/过期：404 `session_not_found`。
客户端不再收到失效错误后自动绑定新 Session 并重发；当前消息进入可见失败状态。
poll/ACK 仍按 owner 共享游标处理，不能按角色跳过后推进 ACK。真机联合验收尚未完成。

2026-11-26：上述迁移已随 PR #21 合并；CI 与真机证据分开，ADB 无设备导致十项真机
验收 NOT RUN。固定 SHA 合同与各端生命周期结果见后端 T4-02 验收报告及 protocol-matrix.json。
本轮只同步交付状态，未更改 grant、错误码、队列、ACK、TTL 或后台行为，未发布 APK。

## 手机 #57 显示投影（2026-11-15）

第一轮 R4：现有 `/mobile/ack` 的累计ack_seq和成功响应不变。后端回执或队列落盘失败
返回503（mobile_ack_persistence_unavailable）并保留信封，同一ACK可重试。
手机继续先持久inbox再ACK、按原ID去重；不重新生成消息/执行工具，不把ACK当作已读。

无 wire 变更。本地入队后即可显示有时限的等待动画，不能据此认定远端 running。失败气泡当下可操作，刷新/重启隐藏旧终态本地气泡；保留现有请求身份与诊断，late final/历史确认仍可恢复真实回复。已进入链路且结果未知的请求保留原幂等身份，禁止自动重发。

## 手机 #55 未发送消息期限与取消（2026-11-15）

本机 queued 从 queued_at（旧快照回退 created_at）起满一分钟转 expired，长按取消转 cancelled；两者保留失败气泡及载荷，但退出自动发送和100条有效队列容量。已派发等待回复不受此期限影响。重启先清过期项，手动重试刷新排队时间；取消和派发原子互斥。无 mobile wire、后端设置或桌面功能变更，复用本机投递详情观察。完整三面检查、兼容和64MiB存储边界见 [#55说明](../mobile/chat-queue-deadline-55.md)。

## 手机发送恢复修订（2026-11-15，#54）

手机 Outbox v1 不变；失败/未知条目留存对账，后续 queued 按序继续。单次本机发送期限120秒；超时不代表后端取消，未知不自动重发。HTTP 迟到结果、WS/poll/history 继续按原 scoped request_id 去重；鉴权、session、mobile wire、ACK/cursor/TTL、后台通知不变。人工查询只补读现有消息，未接入 mobile request 状态端点。此规则覆盖旧文档中“未知阻塞后续”和“未知请求由用户同ID重发”的描述；只有明确可重试失败复用原ID/载荷。管理面、桌面无新设置。详见 [恢复边界](../mobile/chat-queue-recovery-54.md)。

## R2 前台最终消息分发（工单43，本地 current）

`/ws/mobile` 独立于desktop，握手固定Bearer/session/client instance。ready含mode=final_only、session_id、generation、char_id/domain/client_type；final包含同代scope与message信封，message包含id=msg_id=turn_id、request_id、user_id、char_id、domain、content/display_text、artifacts、timestamp、critical_written=true，不含seq。绑定在持久成功后才发布；客户端同一身份按段出现次数合并HTTP/poll/history/WS，不重复生成或ACK。ping每20秒，客户端回同代pong；45秒无响应关闭。任何其他客户端帧拒绝，旧代不能改新UI。

`/mobile/history`（memory.read + X-Presence-Session）返回messages/next_before，按history_index降序，每页50，索引仅分页，跨日可补收且不推进ACK；原chat-log按日读取也投影长期身份与富展示。初次只补最新页，更旧历史按需；同一会话重连补内存边界后的全部页。最终投影受原证据墓碑/删除约束。HTTP critical_written=false为不确定，不能把正文当成功；失败、取消、超时停止指示并原请求对账。当前不发暂态半句。未来delta须request_id+stream_id临时关联、显式绑定turn/msg，且有失败/取消/超时收尾；未实现的delta不能冒充完成。

后台停止连接与重试；前台重新绑定与HTTP对账。传输开关只在后端管理面，关闭即HTTP；全局seq/TTL/inbox精确确认、Android通知保留。旧服务端降级HTTP。上线前无投影的旧记录和无父turn的独立贴纸/behavior不伪造补全；资源失效仍不可用。真机/V2Ray与p50/p95比较未验收，未部署。

## 2026-10-24 R0/R1 完整消息交接

前台收件统一8秒打开阶段/总期限、取消与receive epoch，连续wait=25/limit=50补拉；原生网络epoch只负责恢复信号。所有poll信封先写原pending inbox再服务端ACK。新增settings `peekPendingMobileEnvelopes`（非删除）与 `ackPendingMobileEnvelopes`（origin/owner/charId下精确id+seq），legacy consume保留；新完整metadata不主动执行行为。既有getBackgroundPollStatus继续只读数量/上限，无新服务端真值或开关。后台回源失败保留signal并1秒起、上限30秒退避；网络恢复即补拉，15分钟alarm保留为系统补偿。完整字段/三面/未验收边界见 [可靠消息收件](../mobile/reliable-message-delivery.md)。

## 2026-10-24 连续收件与网络恢复（工单42 R0b/R1a）

前台改为单任务连续HTTP长轮询（wait=25、limit=50），每次成功后100ms让出事件循环即补下一页；异常按1/2/4/8/16秒退避，避免空响应忙循环。history hydration并行，不再挡住首次收件。暂停/恢复、身份变化和网络变化取消旧收件，receive epoch隔离迟到回包和finally，不影响发送request_id。

原生 `presence_mobile/network` EventChannel只发送递增epoch，默认网络可用/丢失/路由变化150ms合并；由独立MobileNetworkObserver与NetworkStatusService接入ChatController，AppShell不增加领域状态。复用已有ACCESS_NETWORK_STATE，不变更权限、VPN路由或后端配置。48项Flutter相关回归与原生网络观察生命周期1项通过；真实V2Ray/设备切网仍待验收。

## 聊天交接根因修复（2026-10-08）

工单 27 / 后端 271：历史 plain/display 与 HTTP/poll 使用同份 ledger 显示正文；刷新保留失败状态及原请求，assistant 成功证据优先于迟到 HTTP 错误；前台周期交接 native pending 并补偿 poll。Android 去掉固定 30 分钟冷却，重连立即补拉、有界分页排空；pending 500 条且满载拒绝 ack，不静默淘汰。既有 getBackgroundPollStatus 新增可选 pendingCount/pendingLimit，能力检查只读展示；AppSettingsStore、PlatformSettingsChannel 和 MainActivity 同步。旧测试模式方法/偏好仅兼容。详见 [根因复查](../mobile/chat-handoff-2026-10-08.md)。真机/Doze/真实模型仍 observe，consume 崩溃窗口与后台产物元数据仍 open。
## 聊天恢复补全（2026-10-07）

既有 native pending envelope 增加可选 request_id，Android toJson/toMap 与 Dart 解析同步；它只用来确认原逻辑发送，不作为 msg_id/turn_id。seen 表示通知投递，不证明页面已显示；启动、恢复、通知点击按页面身份回放 pending。chat-log entries 的可选 ts/user_ts 提供精确排序；tool_activity 可带 turn_id/request_id。POST/mobile/chat、poll/ack/TTL、SharedPreferences 与 MethodChannel ABI 不变。请求 ID 改为 req_ 加 32 位随机 hex，仍符合原 opaque 字符串校验。同作用域 grant 重绑不重开 receipt 执行空间。
