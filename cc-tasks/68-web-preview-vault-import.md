# 68 浏览器预览编译修复

- [x] 定位：lib/pages/shell/vault_actions.dart:38 调用的函数定义在 lib/widgets/vault_form_widgets.dart:356；Dart import 不会传递导出。
- [x] 修复调用方导入（lib/pages/shell/vault_actions.dart:5）；仅本仓依赖修复，无跨端影响。
- [x] 隔离目录执行 flutter build web --debug --no-pub：PASS（41.8s）；flutter test --no-pub test/vault_controller_test.dart：5/5 PASS。不替代浏览器交互或真机验收。
