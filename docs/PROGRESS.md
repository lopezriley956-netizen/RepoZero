# PureRep 当前进度

更新于 2026-12-22 · **03-01 分化训练首页已通过合成样例独立验收**

当前分支 `codex/03-01-training-home`，基于换机分支 `43f6be1`。Windows 已复核 Flutter 环境和测试，原手机签名及覆盖安装未核验。

用户是产品负责人，日常对接「PureRep · 00 项目总控」。各项工作由用户逐项启动。

| 范围 | 状态 | 可核对的记录 |
| --- | --- | --- |
| 七轮产品规划 | 共识已整理 | [产品需求](PRD.md) · [设计边界](DESIGN.md) |
| 小组分工 | 四岗已确认并参与 00 | [职责与交接](../AGENTS.md) · [八项决定](DECISIONS.md) |
| 00 项目初始化 | ✅ 已通过独立验收 | [00 交付清单](tasks/00.md) · [验收记录](QA.md) · [任务索引](ROADMAP.md) |
| 01 产品设计 | 01-01、01-02、01-03 已验收 | [品牌](tasks/01-01.md) · [UI 规范](tasks/01-02.md) · [核心原型](tasks/01-03.md) |
| 02 工程基础 | 02-01 至 02-03 已完成并通过验收 | [环境和工程初始化](tasks/02-01.md) · [架构与数据库](tasks/02-02.md) · [主题、路由和国际化](tasks/02-03.md) |
| 03 至 08 | 仅 03-01 已验收，其余待启动 | [数据与迁移](DATABASE.md) · [待办](BACKLOG.md) |

## 品牌与交互原型

产品负责人已选定 [B 双片负形 P](../assets/brand/README.md)，确认保留[明暗两套 UI 规范](../assets/ui/README.md)。可在本地打开[组件预览](../assets/ui/preview.html)，查看[明暗对照](../assets/ui/preview.png)、[失败重试](../assets/ui/retry.png)和[键盘示例](../assets/ui/keyboard.png)。

本地分支 `codex/01-03-core-prototype` 基于 UI 规范提交 `a1893c6`。原型经[独立复测](QA.md)通过。四分化模板与三分化进度隔离，真机、系统键盘、读屏与真实保存尚未验证。窄屏大字时需要滚动查看计时器。

打开[核心原型](../assets/prototype/index.html)，可从首页的计划名称切换到「四分化训练」。[使用说明](../assets/prototype/README.md)列出胸、背、腿、肩臂各自的 A/B 动作与三条走查路径。另见[四分化首页](../assets/prototype/four-day.png)、[训练记录](../assets/prototype/training.png)、[进度选择](../assets/prototype/choice.png)和[验收记录](QA.md)。

## 02-01 工程基线

[02-01](tasks/02-01.md) 位于本地分支 `codex/02-01-flutter-baseline`，基于 01-03 提交 `a3ad6f9`。采用 [D13](DECISIONS.md) 的开发标识与最低版本。已配置 Flutter 3.50.3、Dart 3.14.3 和 Android 工具链。见[运行步骤](../README.md)、[品牌首屏](../lib/ui/appearance.dart)和[基础测试](../test/widget_test.dart)。

[独立验收](QA.md)通过格式、静态分析、3 项组件测试及 Android 调试构建、安装与重启。Android 7.0 模拟器实测[浅色](evidence/02-01/android-light.png)与[深色](evidence/02-01/android-dark.png)。02-01 的范围只到品牌首屏。iOS 只核查工程配置与图标，真机与调试提示见[待办](BACKLOG.md)。

## 02-02 数据层

[02-02](tasks/02-02.md) 在 `codex/02-02-architecture-database` 接入 [SQLite 与训练仓储](DATABASE.md)。已实现按组提交、重试去重、活动训练恢复和 v1 到 v2 的保护性升级。项目测试 22/22，独立复测 8/8，见[验收记录](QA.md)。

Android 16 真机验证首屏和隔离合成库的强退恢复，已恢复正常入口并清理样例。之后修复了错误索引造成混读的风险，最终包已在 Android 7.0 模拟器验证。真机复核最终修复与 iOS 构建仍见[待办](BACKLOG.md)。此阶段仅接入数据层。

## 02-03 工程基础

[主题、路由和国际化](tasks/02-03.md) 在 `codex/02-03-theme-routing-i18n` 接入三入口、明暗主题、中英文以及 kg/lb 和日期显示。启动时本地数据库就绪后进入[训练首页](evidence/02-03/train-zh.png)。可选上肢 A 或下肢 A，勾选动作，按系统返回后从[计划](evidence/02-03/plans-zh.png)或[我的](evidence/02-03/display-en.png)恢复[原训练进度](evidence/02-03/resumed-en.png)。

正式测试 30/30，独立复测 13/13，含 160 组继续条布局。[Android 7.0 模拟器](QA.md)实测启动、重启、滚动后最小化、[窄屏大字](evidence/02-03/narrow-zh.png)和跨页继续。示例不写入训练历史，重启会清除示例和临时偏好。2026-12-19 在 Android 16 真机完成覆盖升级、冷启动、上肢示例跨页继续、显示转换与下肢示例勾选。真机验证范围见[验收记录](QA.md)，iOS 尚未运行。

## 03-01 当前交付

[分化训练首页](tasks/03-01.md)默认推拉腿三分化，支持切计划、手选 A/B、加号菜单和跨页继续。查看[浅色](evidence/03-01/light.png)和[深色](evidence/03-01/dark.png)组件预览。样例不写入真实历史，重启后清空。

Windows 执行 `dart format --output=none --set-exit-if-changed lib test tool`（33 文件无变动）、`flutter analyze --no-pub`（无问题）、`flutter test --no-pub --reporter expanded`（63/63）。[独立验收](QA.md)覆盖新场景和旧路径。本轮未运行 Android 或 iOS 设备，详见[待办](BACKLOG.md)。

等待产品负责人确认体验并单独启动下一项。
