# PureRep 当前进度

更新于 2026-12-18 · **02-02 架构与数据库已通过独立复测**

项目目录为 `D:\CoralWork\Information\gymapp`。用户是产品负责人，日常对接「PureRep · 00 项目总控」。各项工作由用户逐项启动。

| 范围 | 状态 | 可核对的记录 |
| --- | --- | --- |
| 七轮产品规划 | 共识已整理 | [产品需求](PRD.md) · [设计边界](DESIGN.md) |
| 小组分工 | 四岗已确认并参与 00 | [职责与交接](../AGENTS.md) · [八项决定](DECISIONS.md) |
| 00 项目初始化 | ✅ 已通过独立验收 | [00 交付清单](tasks/00.md) · [验收记录](QA.md) · [任务索引](ROADMAP.md) |
| 01 产品设计 | 01-01、01-02、01-03 已验收 | [品牌](tasks/01-01.md) · [UI 规范](tasks/01-02.md) · [核心原型](tasks/01-03.md) |
| 02 工程基础 | 02-01、02-02 已验收 | [环境和工程初始化](tasks/02-01.md) · [架构与数据库](tasks/02-02.md) |
| 03 至 08 | 待启动 | [数据与迁移](DATABASE.md) · [待办](BACKLOG.md) |

## 当前交付

产品负责人已选定 [B 双片负形 P](../assets/brand/README.md)，确认保留[明暗两套 UI 规范](../assets/ui/README.md)。可在本地打开[组件预览](../assets/ui/preview.html)，查看[明暗对照](../assets/ui/preview.png)、[失败重试](../assets/ui/retry.png)和[键盘示例](../assets/ui/keyboard.png)。

本地分支 `codex/01-03-core-prototype` 基于 UI 规范提交 `a1893c6`。原型经[独立复测](QA.md)通过。四分化模板与三分化进度隔离，真机、系统键盘、读屏与真实保存尚未验证。窄屏大字时需要滚动查看计时器。

打开[核心原型](../assets/prototype/index.html)，可从首页的计划名称切换到「四分化训练」。[使用说明](../assets/prototype/README.md)列出胸、背、腿、肩臂各自的 A/B 动作与三条走查路径。另见[四分化首页](../assets/prototype/four-day.png)、[训练记录](../assets/prototype/training.png)、[进度选择](../assets/prototype/choice.png)和[验收记录](QA.md)。

## 工程交付

[02-01](tasks/02-01.md) 位于本地分支 `codex/02-01-flutter-baseline`，基于 01-03 提交 `a3ad6f9`。采用 [D13](DECISIONS.md) 的开发标识与最低版本。已配置 Flutter 3.50.3、Dart 3.14.3 和 Android 工具链。见[运行步骤](../README.md)、[品牌首屏](../lib/main.dart)和[基础测试](../test/widget_test.dart)。

[独立验收](QA.md)通过格式、静态分析、3 项组件测试及 Android 调试构建、安装与重启。Android 7.0 模拟器实测[浅色](evidence/02-01/android-light.png)与[深色](evidence/02-01/android-dark.png)。应用仅显示品牌首屏，训练流程仍在浏览器原型中。iOS 只核查工程配置与图标，真机与调试提示见[待办](BACKLOG.md)。

## 当前工程

[02-02](tasks/02-02.md) 在 `codex/02-02-architecture-database` 接入 [SQLite 与训练仓储](DATABASE.md)。已实现按组提交、重试去重、活动训练恢复和 v1 到 v2 的保护性升级。项目测试 22/22，独立复测 8/8，见[验收记录](QA.md)。

Android 16 真机验证首屏和隔离合成库的强退恢复，已恢复正常入口并清理样例。之后修复了错误索引造成混读的风险，最终包已在 Android 7.0 模拟器验证。真机复核最终修复与 iOS 构建仍见[待办](BACKLOG.md)。当前应用保留品牌首屏，训练页面尚未接入。

## 下一项交接

[02-03 主题、路由和国际化](tasks/02-03.md)等待产品负责人单独启动。
