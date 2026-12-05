# PK-FE-HYGIENE-R2 — Mobile 部分施工清单

工单总览见施工工作区 PROGRESS（presencekit-fe-hygiene-r2-work）。本文件只跟踪 Mobile 仓内条目。

## S1 删除旧 ThemePaletteSheet
- [x] 全仓检索 ThemePaletteSheet/_ThemePaletteSheetState 及专属辅助（_ThemePreview/_PaletteRole/_ColorDot 本文件版）：lib+test 零调用（证据：settings_editor_widgets.dart 原 380–835 行簇内自引用）
- [x] 删除旧编辑器簇（456 行）及独占 import（character_naming）
- [x] 结构门禁 settings_editor_widgets.dart 历史豁免移除（1013 → 556 行，已低于通用 650 上限）
- [ ] flutter analyze / flutter test（本机无 Flutter 工具链，not-run，待 CI/Windows 补跑）

## S4 Controller 生命周期与 ShellHost 收口
- [x] StudioController/CapabilityStatusController 唯一所有者与 dispose 契约（ShellRouteView 持有，State dispose 调用；懒创建、dispose 幂等、不为释放而实例化）
- [x] ShellHost 按协作者真实依赖拆窄接口（ShellCoreHost + Connection/Device/Session/Settings/Vault/Route 六个领域接口，成员按各协作者实际用量生成并脚本断言）
- [x] 生命周期测试已写（test/shell_route_view_lifecycle_test.dart：懒创建/复用/释放/幂等/释放后新建）；本机无 Flutter 工具链 not-run，待 CI/Windows 补跑

## S6 设置与主题模块拆分
- [x] theme_widgets 按预设管理/颜色编辑/选择器拆分（保留聚合导出）：theme_preset_manager.dart（280 行）/ theme_color_editor.dart（287）/ free_color_picker.dart（251）/ theme_sheet_parts.dart（53，共享件 _SheetHeader/_ColorDot 跨文件改内部名 ThemeSheetHeader/ThemeColorDot）；theme_widgets.dart 改为 8 行聚合导出，旧 import 方零改动
- [x] settings_widgets 以 SettingsPage 为组合根拆展示区：Appearance/Dream 两大模块整块抽为 settings_appearance_section.dart（293）/ settings_dream_section.dart（211），构造参数由脚本按块内实际引用字段生成；settings_widgets.dart 806 → 452 行
- [x] settings_editor_widgets 通用控件与具体编辑器分离：SettingsRow/PromptOptionChips/AttachSheet 入 settings_editor_controls.dart（186），头像裁剪/背景编辑器留 settings_editor_widgets.dart（384）并 re-export 控件文件
- [x] 结构门禁豁免收缩：theme_widgets(837)/settings_widgets(815) 两条历史豁免已移除（均低于通用 650）；行数上限脚本仿真全仓通过（仅 HEAD 既有的 composer.dart 689 无豁免、chat_widgets.dart 11>10 两处与本单无关的基线不一致，未动）
- [ ] flutter analyze / flutter test（本机无 Flutter 工具链，not-run，待 CI/Windows 补跑）

## S7 Mobile 门禁与文档
- [x] 未用 import 清理：S4/S6 涉及文件逐 import 符号核查，theme_sheet_parts.dart 一处确凿未用 l10n import 已删；其余命中均为扩展/ re-export 误报（context.l10n、SettingsRow 经 re-export、DreamPage）
- [x] 生命周期测试沿用 S4 的 shell_route_view_lifecycle_test.dart（已写，not-run 待 CI/Windows）
- [x] 架构文档更新（docs/mobile/flutter-structure.md）：三文件豁免移除、设置/主题拆分现行结构、ShellHost 窄接口与 ShellRouteView 所有权、composer.dart 既有超限记为结构债
