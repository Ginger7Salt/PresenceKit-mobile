# 工单 60：移动端连接/发送反馈修复、创作空间接口修复与记忆接入

## 目标
1. 解决手机前端偶发比桌面慢、发送后不知是否已发出/角色是否在回复、以及后台切回/后端重启后页面一直连不上且发送红色感叹号直到杀后台重进才恢复的问题。
2. 参考桌面端 `Emerald-client` 与后端 `Emerald-presence/admin/routers/studio.py`，修复创作空间点击进入为空及产物库字段不匹配、缺 `char_id` 的问题，并补全阅读展示。
3. 参考桌面端 `MemoriesSection` / `private_space.rs`，接入记忆摘要（`/memory/{user_id}/mid-term`、`/memory/{user_id}/episodic`）与今日动向（`/moments/today`）及日记摘记到手机端「生活」页。

## 任务清单

- [x] 1. 传输层连接池隔离与陈旧连接/超时恢复（`backend_transport.dart`、`chat_api.dart`、`http_request_budget.dart`、`chat_connection.dart`）
  - 验收：长轮询 `/mobile/poll` 与 `/mobile/chat` 独立客户端，不共享 `transportSharedClient`；`connectionTimeout` 提升至 10s；网络切换、`SocketException`/`TimeoutException` 自动调用 `resetConnectionPool()` 清理陈旧 keep-alive 池；`resumePolling()` 不再先起 25s 长轮询阻塞 `refreshConnection()` 与发件队列。
  - 证据：`lib/services/api/backend_transport.dart:57,90,144,147`、`lib/services/api/chat_api.dart:333,408`、`lib/services/http_request_budget.dart`、`lib/controllers/chat/chat_connection.dart:154,175,298`；测试 `test/backend_transport_recovery_test.dart`、`test/mobile_receive_loop_test.dart`、`test/mobile_poll_lifecycle_test.dart` 通过。
- [x] 2. 会话 `session_not_found` 自动失效与启动/恢复自愈（`chat_media.dart`、`chat_dispatch.dart`、`chat_history.dart`、`conversation_control.dart`、`chat_connection.dart`、`chat_outbox.dart`、`app_shell.dart`）
  - 验收：收到 `404 session_not_found` 时保持 T4 语义（不自动重放本次失败请求），但立即清除过期 `presenceGrant`；`outboxStateForDispatchError` 将 `404 session_not_found`（非 `outcome_unknown`）归为 `retryableFailed` 以便用户重试；`resume`/刷新时通过 `ensureSessionReadyForRefresh` 自动重拉 `loadPromptAssets()` 与会话能力。
  - 证据：`lib/controllers/chat/chat_dispatch.dart:19-42,331`、`lib/controllers/chat/chat_media.dart:138`、`lib/controllers/chat/chat_history.dart:254,337`、`lib/controllers/conversation_control.dart:87`、`lib/pages/shell/session_actions.dart:57`、`lib/pages/app_shell.dart:212-213`；测试 `test/delivery_studio_memory_regression_test.dart`（`404 session_not_found invalidates grant so next retry rebinds and succeeds`）、`test/chat_recovery_upload_test.dart`、`test/error_transport_dispatch_test.dart` 通过。
- [x] 3. 聊天发送进度、未知状态与连接异常可见反馈（`you_message.dart`、`chat_runtime_state.dart`、`chat_delivery_details.dart`、`chat_scene.dart`、`app_zh.arb`/`app_en.arb`）
  - 验收：不破坏 `chat_interaction_regression_test.dart`；排队/发送中显示轻量进度提示、未知状态显示温和详情入口图标；`himTyping` 在服务端仍有活跃执行时继续保持提示；连接/历史/轮询出错时在聊天顶部显示自然语言轻提示条（点击打开详情或刷新）。
  - 证据：`lib/widgets/chat/you_message.dart`、`lib/widgets/chat_delivery_details.dart:9-10`、`lib/widgets/chat_scene.dart:246`、`lib/controllers/chat/chat_runtime_state.dart`、`lib/l10n/app_zh.arb`、`lib/l10n/app_en.arb`；测试 `test/delivery_studio_memory_regression_test.dart`、`test/chat_interaction_regression_test.dart`、`test/mobile_outbox_deadline_test.dart` 通过。
- [x] 4. 修复创作空间接口与详情页（`studio_models.dart`、`studio_api.dart`、`studio_controller.dart`、`studio_hub_page.dart`、`studio_space_detail_page.dart`、`studio_item_card.dart`、`route_view.dart`、`app_shell.dart`、`session_actions.dart`）
  - 验收：点击空间改调 `GET /spaces/{space_id}?char_id=...` 解析 `items`；产物库 `GET /studio/library?char_id=...` 解析 `artifacts` 与 `self_items`；补齐 `GET /studio/self-item` 只读正文查看、便签正文、清单/表格结构化组件、产物预览与日记引用展示；保持无用户侧创建空间按钮。
  - 证据：`lib/services/api/studio_api.dart:11,33,73`、`lib/models/studio_models.dart`、`lib/controllers/studio_controller.dart:92`、`lib/widgets/studio/studio_item_card.dart`、`lib/widgets/studio/studio_hub_page.dart`、`lib/widgets/studio/studio_space_detail_page.dart`；测试 `test/studio_space_ownership_test.dart`、`test/delivery_studio_memory_regression_test.dart` 通过。
- [x] 5. 接入记忆页（`memory_models.dart`、`memory_api.dart`、`memory_controller.dart`、`life_hub_page.dart`、`route_view.dart`、`app_shell.dart`、`session_actions.dart`）
  - 验收：通过 `MemoryController` 读取 `mid-term` + `episodic` 记忆摘要、`/moments/today` 与日记摘记，渲染在 `LifeHubPage` 记忆页，支持加载/失败重试/展开与诚实空态；切角色或切节点时正确失效并重载。
  - 证据：`lib/models/memory_models.dart`、`lib/services/api/memory_api.dart`、`lib/controllers/memory_controller.dart:10`、`lib/widgets/life_hub_page.dart`、`lib/pages/shell/route_view.dart`；测试 `test/delivery_studio_memory_regression_test.dart` 通过。
- [ ] 6. 更新本地化文案、文档与测试并跑通检查（partial：定向 15 个测试文件全过；全量有 3 项既有基线 UI 失败；实机验证 `not-run`）
  - 本地已通过：`flutter analyze --no-pub`（No issues found）；定向 15 项测试集 `150/150` 通过（含 `localization_contract_test.dart`、`flutter_structure_gate_test.dart`、`studio_space_ownership_test.dart`、`chat_recovery_upload_test.dart`、`mobile_outbox_deadline_test.dart`、`chat_interaction_regression_test.dart`、`error_transport_dispatch_test.dart`、`backend_transport_recovery_test.dart`、`mobile_receive_loop_test.dart`、`mobile_poll_lifecycle_test.dart`、`profile_appearance_controller_test.dart`、`shell_route_view_lifecycle_test.dart`、`conversation_control_test.dart`、`app_shell_structure_test.dart`、`delivery_studio_memory_regression_test.dart`）。
  - 全量 `flutter test --no-pub` 结果：`+576 -3`，失败 3 项均为 `HEAD 822c1ad` 上未触及组件的既有布局/交互测试（`layout_interaction_test.dart`、`ui_regression_51_test.dart:193` 的 `ReferenceHeader` 溢出/缺 `chat-connection-dot`，以及 `widget_test.dart:95` `Composer` 距底 740 vs 800）。
  - 实机验证：`not-run`（未连接真实后端与真机实测，仅用本地 `HttpServer` 与 widget 测试验证）。
