# 67：T4-CONTROL 持久语音队列补验（2026-11-30）

- [x] 核对正式合同：回执归属 owner/char/domain/world/channel，不绑定 grant ID；outbox 另隔离 origin。同角色显式恢复允许原 ID 的未发送队列继续，禁止跨角色派发与已执行请求自动重放。
- [x] 在现有 `test/chat_recovery_upload_test.dart` 扩展 Controller + 持久 Store 回归：已入队 voice receipt 在 B 不可见也不发送；回 A 新 grant 保留正文、原 request_id 与 receipt；再次重开不执行第二次。测试名 `persisted queued voice stays in A and resumes with a fresh A grant`，1 passed。
- [x] 复用 control/recovery/upload/outbox deadline/interaction/voice/realtime 回归：`flutter test test/conversation_control_test.dart test/chat_recovery_upload_test.dart test/mobile_outbox_deadline_test.dart test/chat_interaction_regression_test.dart test/voice_input_controller_test.dart test/mobile_realtime_test.dart`，104 passed。
- [x] 无产品实现、协议、权限、配置或设置变更；无新增运营状态，未改变 final-only、poll/ACK、恢复权限或通知。不涉及发布构建。
- [ ] 原生双端 + 实体手机控制/lifecycle 验收：NOT RUN，实体手机 keyguard showing=true；不把本地测试当实体证据。
- [x] 当前提交 CI 与合并证据：[PR #27](https://github.com/cicikat/PresenceKit-mobile/pull/27) 已合并，main `b3107bdaf9a5c3411e72c81559afc0214fa2e96a`；[CI](https://github.com/cicikat/PresenceKit-mobile/actions/runs/46398925333) Flutter / finance-native success，[instrumented](https://github.com/cicikat/PresenceKit-mobile/actions/runs/46398925477) success，均对应本单 merge；不冒充实体证据。

完整 backend 审查、ID 边界、SHA 组合与未完成矩阵见后端 `docs/refactors/t4-control-acceptance.md`。桌面本次无修改，定向 45 tests passed。五个平台插件生成文件为既有并行改动，不纳入本单。无部署、安装或正式发布。

用户随后解锁并要求继续，已在独立 `com.presencekit.mobile.dev.t4control` debug 包补验；上面的“无安装/锁屏”仅为初始检查点，正式包与现用数据未触碰。基于上述 merge 和 backend `b8fdd2dacbc7b07bc97d325490ab2dd486c9e7da` 的实体 stop runner **1 passed / 32s**：手机真实按钮停止本机正在合成模型边界等待的执行，也停止 desktop scoped HTTP 发起的执行；两条 stopped 在隔离 event ledger 中均无正式 events 记录。手机长按删除/desktop recovery scope HTTP 恢复/手机重读/再次删除及 A→B→A 隐藏已实测，最终删除/恢复/再删除与角色隔离 runner **1 passed / 50s**；其余 NOT RUN 以 backend 报告为准。原生桌面窗口、真实 provider 和完整生命周期矩阵仍未完成，不标整体 verified。临时 harness 的 Finder/滚动定位及重复恢复操作号失败均保留，不改产品断言。
