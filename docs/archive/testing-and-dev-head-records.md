# docs/quality/testing-and-dev.md 头部施工/验收记录（归档）

> 2026-12-02 文档轻修：以下内容原位于 `docs/quality/testing-and-dev.md` 的现行正文标题之前，整段移入此处保留；现行正文见 [docs/quality/testing-and-dev.md](../quality/testing-and-dev.md)。正文文字逐字未改。

---

## 手机 #55 必跑发送回归

修改聊天调度、会话准备、Outbox或消息菜单后，须运行 flutter test test/chat_recovery_upload_test.dart test/mobile_outbox_deadline_test.dart test/chat_interaction_regression_test.dart，并通过既有CI全量flutter test。59秒仍排队、60秒未发即失败、已派发等待不失败、重启不补发、取消与派发只能有一个成功均为验收约束。细节见 mobile/chat-queue-deadline-55.md。

## 手机 #54 发送队列恢复验证（2026-11-15）

flutter gen-l10n成功；最终flutter analyze --no-pub零问题。标准Flutter全量437项通过（build/chat-recovery-54-tests.log），最终界面交互/五布局渲染40项通过（build/chat-recovery-54-ui.log）。控制器与布局渲染定向63项通过；覆盖失败/未知不阻挡后续、120秒本机期限（测试注入短期限）、迟到成功/失败、旧scope、旧控制器快照保护、原队列重启、422不可机械重试、附件快照和原请求去重。五布局恢复状态截图已检查，深浅主题查询图标/文字可见，320px/1.4倍字/键盘与草稿保留回归通过。

Dev debug APK构建成功（Gradle72.7秒），build/app/outputs/flutter-apk/app-dev-debug.apk，SHA-256 DC816BBB3BAFF8DEC9D45C39908C13C25EE16AA9BEECF99534A5047413C945FB。adb仅只读核对手机正式包1.3.0+77；未覆盖安装或正式发行，真实弱网/后台/杀进程/升级/真实后端往返not-run。

一次开启截图导出的全量出现既有Dream预设Unknown dream preset（436通过/1失败），失败用例单独与随后标准全量均通过；原失败日志保留为build/chat-recovery-54-export-tests.log，未删测/跳过/修改Dream代码，疑似ID时间戳碰撞已记known-issues。无后端/桌面运行代码、设置、权限或wire字段变更；[行为与剩余依赖](../mobile/chat-queue-recovery-54.md)，[逐项工单](../../cc-tasks/54-chat-queue-recovery.md)。

## 手机 #52 跟随、等待与直连（2026-11-15）

最终Flutter全量428项通过，`flutter analyze --no-pub`零问题；含#51五顶栏/连接点/日夜/权限/大字回归和协议fixture。Android本轮XML：MobileDeliveryStateStore14、SettingsChannelDelivery5、MobileNotificationDelivery2、BackendSecurityPolicy2，共23项，failures/errors/skipped均0（本机2026-11-15 02:38写入）。Gradle命令经历60/120秒工具超时及一次进程收尾错误，最终测试报告实际已生成；不将命令错误本身计为通过。

Dev APK构建成功，Gradle73.4秒；`build/app/outputs/flutter-apk/app-dev-debug.apk` SHA-256 `DD0A8E559BADBB39DD128231F69C32C1B8367AD6A159B213405A47D0FD422490`。无连接设备，未安装/发布；滚动/后台/杀进程/网络/VPN关闭直连NOT RUN，远端running恢复BLOCKED。无新增跨端运行契约；[根因、合成用例和网络证据/回滚计划](../mobile/chat-follow-wait-direct-52.md)。

## 手机 #51 UI 回归（2026-11-14）

`flutter analyze --no-pub` 零问题；Flutter 全量425项通过，UI/权限/结构定向14项通过。Dev APK构建成功（Gradle24.9秒），SHA-256 `D1F1C842E6C7F1FE794A5F241D2343678786C6E497A0503214DB521D87FAA012`。日夜与五种顶栏离屏截图已检查，320px/1.8倍字无布局异常；无连接设备，真机、权限往返、切网及安装升级仍NOT RUN，未安装/发布。纯UI，无跨端影响；[报告与前后截图](../mobile/ui-regression-51.md)。

## 手机 #48 Kotlin跨盘缓存（2026-11-14）

仓库级设置kotlin.incremental=false；原 `flutter build apk --release --flavor prod --build-name 1.3.0 --build-number 74` 连续成功（总88.19/34.17秒），另强制重编package_info_plus目标成功。三份完整日志中的different-roots/cache-close/daemon异常均0。APK包名/版本和历史证书核验一致，47,288,274字节，SHA-256 `836B07A013C170A4C961D8D3D60BADE888FAB269562556B42F334646C6CA04C8`。未安装/发布，无跨端影响；耗时取舍、日志与回滚见 [#48报告](../quality/kotlin-cross-drive-48.md)。

## 手机 #49 本地验证（2026-11-14）

gen-l10n成功、analyze零问题、Flutter全量416项通过；Android通知/收件存储/回源恢复19项通过。Dev APK成功（Gradle20.0秒），SHA-256 `1CDFDBF3BC2CDEF4DDF817A0932901BEEBDF5D51D7583D948A60575CD4CFD1F3`。无设备，未安装/发布；权限往返、FCM/SSE/前后台/ROM通知仍NOT RUN。后端逐项effective/上报观测及running查询仍open，见 [#49报告](../mobile/device-permissions-relay-49.md)。

## 手机 #50 本地验证（2026-11-14）

`flutter analyze --no-pub` 零问题；`flutter test --no-pub --reporter compact` 全量411项通过。覆盖队列重复回调/skip/422、1/10/50条并发到达的锚点及删除回退、各主题/大字/键盘/草稿和原收件契约。`flutter build apk --debug --flavor dev --no-pub` 成功（75.9秒），`build/app/outputs/flutter-apk/app-dev-debug.apk`，SHA-256 `37512AD9998A0F9A054FFB12B964ED41D23D5336EE190AA3384B14098E4BBD28`。本次构建复现 package_info_plus C: Pub Cache 与 D: 项目的 Kotlin different roots 异常，daemon fallback 后成功；由手机 #48 独立处理。

无连接设备，未安装、未正式发布；50-01～50-14 真机/日志/升级全部 NOT RUN。手机 running 接口仍 open，权限与通知由 #49 收尾。详见 [#50 根因及依赖](../mobile/chat-reliability-50.md)。

## 手机前台实时 R2（2026-10-25，工单43）

Flutter相关124项通过；最后request/turn绑定及WS成功即停止生成指示的收尾后，R2/发送恢复/揭示/协调器49项再次通过；最终flutter analyze零问题。最终 `flutter build apk --debug --flavor dev --no-pub` 成功，产物 `build/app/outputs/flutter-apk/app-dev-debug.apk`，SHA-256 `30E5060FA6CDC5B9E5EAD38807BF9B0DD938F8EFE8E712E5622D9AB379F96C3C`。证据日志 `build/review/mobile-r2/`：flutter-tests.log、final-tests.log、analyze.log、dev-build.log；管理面实际fragment/JS的隔离浏览器开关截图 admin-realtime-enabled.png。

后端相关173项通过，最后R2的29项通过；提交47459af/ba7b1f1。自动测试覆盖真实本地WS和升级黑洞的取消/资源关闭、重复段落及HTTP竞态、持久化失败、清队列后跨日恢复、会话撤权/代际。无新增Flutter文案；桌面与Android后台服务无代码变动。本期fixed final_only，不开启原始模型增量token；未安装、未正式发布、未部署服务器。真实手机、代理/V2Ray、Wi-Fi/流量、Doze/杀进程、真实模型首可见正文p50/p95与双端体验仍not-run，不能用本机reply_apply_ms替代。

## 手机可靠收件 R0/R1（2026-10-25 收尾，工单42）

Flutter 全量393项通过，flutter analyze零问题；Android定向25项（store14、settings5、notification1、network2、pull recovery3）通过；后端ACK/队列/分发相关52项通过。覆盖真实本地CONNECT黑洞与正文停滞的期限/资源关闭、收件取消不误伤发送、历史并行收件、完整inbox及精确确认、后台回源重试、网络变化及带宽噪声隔离。自动测试不代表已验证用户实际V2Ray路径。

最终 flutter build apk --debug --flavor dev --no-pub 成功（构建日志2026-10-24 21:00，2026-10-25复核）；产物 build/app/outputs/flutter-apk/app-dev-debug.apk，SHA-256：0093C42C7C4DFCFFF78E05E0640D8C6CDD540C9E93F8541EF3979CBBAFE2C37E。日志位于 build/review/mobile-delivery-audit/；Android结果在 build/app/test-results/testDevDebugUnitTest/。用户明确手机未连接、不安装；未安装、未部署服务器、未正式发布。真实代理开关/节点、Wi-Fi/流量、前后台/Doze/杀进程、真实模型时延仍not-run。独立手机WS尚未接入，见工单43；三面边界见 [可靠消息收件](../mobile/reliable-message-delivery.md)。

## 梦境 Flow 外观（2026-10-11）

工单 33：flutter gen-l10n 成功；flutter analyze --no-pub 零问题；flutter test --no-pub 全量 376 项通过。flutter build web --no-pub --no-web-resources-cdn 和 flutter build apk --debug --flavor dev --no-pub 均成功。实际 Flutter 网页 390×844 四种主题/日夜截图已检查，预览期间零异常，关闭窗口返回父设置通过；隔离浏览器以 503 fixture 拦截后端，启动阶段有连接异常，不能作为后端连接验收。证据在 build/review/dream-flow/，Dev APK 在 build/app/outputs/flutter-apk/app-dev-debug.apk。未安装、未正式发布；真机 GPU、软键盘、相册、重启与功耗 not-run。纯本机外观，无跨端行为影响。

## 聊天交接复查验收（2026-10-08）

工单 27 / 后端 271：flutter gen-l10n 成功；flutter test --no-pub 全量 327 passed；flutter analyze --no-pub 0 issues；Android :app:testDevDebugUnitTest 指定 MobileDeliveryStateStoreTest（12）、SettingsChannelDeliveryTest（4）、MobileNotificationDeliveryTest（1）共 17 passed。flutter build apk --debug --flavor dev --no-pub 成功，产物 build/app/outputs/flutter-apk/app-dev-debug.apk。没有连接手机、没有安装或正式发布，长回复/弱网/Doze/杀进程/真实模型仍 not-run。后端相关 73 passed；既有 desktop trusted_user_text mock 不匹配的测试单独记录、未改且从定向通过集合排除。详情见 [复查审计](../mobile/chat-handoff-2026-10-08.md)。
