# 67：T4-CONTROL 持久语音队列补验（2026-11-30）

- [x] 核对正式合同：回执归属 owner/char/domain/world/channel，不绑定 grant ID；outbox 另隔离 origin。同角色显式恢复允许原 ID 的未发送队列继续，禁止跨角色派发与已执行请求自动重放。
- [x] 在现有 `test/chat_recovery_upload_test.dart` 扩展 Controller + 持久 Store 回归：已入队 voice receipt 在 B 不可见也不发送；回 A 新 grant 保留正文、原 request_id 与 receipt；再次重开不执行第二次。测试名 `persisted queued voice stays in A and resumes with a fresh A grant`，1 passed。
- [x] 复用 control/recovery/upload/outbox deadline/interaction/voice/realtime 回归：`flutter test test/conversation_control_test.dart test/chat_recovery_upload_test.dart test/mobile_outbox_deadline_test.dart test/chat_interaction_regression_test.dart test/voice_input_controller_test.dart test/mobile_realtime_test.dart`，104 passed。
- [x] 无产品实现、协议、权限、配置或设置变更；无新增运营状态，未改变 final-only、poll/ACK、恢复权限或通知。不涉及发布构建。
- [ ] 原生双端 + 实体手机控制/lifecycle 验收：NOT RUN，实体手机 keyguard showing=true；不把本地测试当实体证据。
- [ ] 当前提交 CI 与合并证据：交付后记录，基线 `7387ee1da56fb073f97d4b06a1e9095853db99f9` CI success 不替代新提交检查。

完整 backend 审查、ID 边界、SHA 组合与未完成矩阵见后端 `docs/refactors/t4-control-acceptance.md`。桌面本次无修改，定向 45 tests passed。五个平台插件生成文件为既有并行改动，不纳入本单。无部署、安装或正式发布。
