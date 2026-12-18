# PureRep 技术架构

工程初始化见 [02-01](tasks/02-01.md)，架构选型见 [02-02](tasks/02-02.md)。实际进展见[项目进度](PROGRESS.md)。

## 02-01 工程基线

- 根目录为单个 Flutter 应用，Dart 包名 `purerep`。平台工程位于 [android](../android/) 和 [ios](../ios/)，应用标识及最低系统按 [D13](DECISIONS.md) 配置。仅用于开发调试。
- [入口](../lib/main.dart)根据系统亮度展示品牌图形和名称。[基础测试](../test/widget_test.dart)检查语义、亮度切换和窄屏大字。运行方法见 [README](../README.md)。本阶段没有导航、训练业务、持久化或应用级主题系统。
- 运行时仅依赖 Flutter SDK，测试使用 SDK 内置的 `flutter_test`。[flutter_lints 6.0.0](https://pub.dev/packages/flutter_lints/versions/6.0.0) 由 Flutter 团队维护，作为开发期静态检查规则。Flutter 及 flutter_lints 均使用 BSD 三条款许可。版本见 [pubspec.lock](../pubspec.lock)，升级时复跑分析和测试。
- Gradle 使用官方 9.5.0 二进制包并在 [Wrapper 配置](../android/gradle/wrapper/gradle-wrapper.properties)中锁定[官方 SHA-256](https://gradle.org/release-checksums/)。Android Gradle Plugin 9.3.1 和 Kotlin 插件 2.4.20 沿用 Flutter 模板，均为构建期工具，采用 Apache 2.0 许可。Android SDK 遵循 [Google 工具许可](https://developer.android.com/studio/terms)。不提交 SDK、用户许可文件、签名、缓存和安装包。
- [品牌资源](../assets/brand/README.md)随应用本地打包。设计预览和图标导出工具不进入应用依赖。

## 已确认的约束

- 使用 Flutter、Dart、SQLite，初期单仓库分模块。优先让作者在 Android 真机上日常训练，长期维护 Android 和 iOS。
- 离线优先。无账号、无行为追踪，训练记录不自动上传，崩溃日志由用户决定是否提交。公开计划按需更新并缓存，基础动作文字和图片内置。
- 中英文起步，支持社区翻译、kg/lb、可选周起始日和系统日期格式。内部文档用中文，代码以英文命名，关键逻辑写清原因。
- 核心逻辑配自动化测试和代码检查。采用第三方依赖前核对维护情况和许可。历史兼容性要求见 [数据与迁移](DATABASE.md)。

## 02-02 选型与边界

2026-12-18 产品负责人确认 [D15、D16](DECISIONS.md)。当前规模下，写入与恢复规则集中在仓储，控制器发布已确认的快照。依赖版本以 [pubspec.lock](../pubspec.lock) 为准。

| 比较项 | 恢复与一致性 | 测试与维护 | 决定 |
| --- | --- | --- | --- |
| [ValueNotifier](https://api.flutter.dev/flutter/foundation/ValueNotifier-class.html) 与 [Riverpod 3.5.0](https://pub.dev/packages/flutter_riverpod) | 两者都需从持久层恢复。前者用不可变快照替换旧值，后者可组织多个异步数据源 | 前者随 Flutter SDK 维护，BSD 三条款。后者由 Riverpod 社区维护，[MIT](https://pub.dev/packages/flutter_riverpod/license)，支持替换提供者测试 | 当前只有一个活动训练，选择 ValueNotifier，直接注入仓储 |
| [sqflite 2.4.7](https://pub.dev/packages/sqflite) 与 [Drift 2.36.0](https://pub.dev/packages/drift) | 均可用 SQLite 事务和迁移。sqflite 明写 SQL，Drift 可生成类型化查询和迁移辅助代码 | sqflite 由 tekartik 维护，[BSD 两条款](https://pub.dev/packages/sqflite/license)。Drift 由 simonbinder.eu 维护，[MIT](https://pub.dev/packages/drift/license)。两者均有近期版本。前者要自行覆盖 SQL 约束，后者的类型化方案需维护生成流程 | 选择 sqflite，生产 Android 与 iOS 共用接口，单独维护真实文件库测试 |
| [sqflite_common_ffi 2.4.8](https://pub.dev/packages/sqflite_common_ffi) 与仅模拟仓储 | 文件库能验证主外键、关闭重开、回滚和只读保护，模拟仓储适合测试反馈顺序 | tekartik 维护，[BSD 两条款](https://pub.dev/packages/sqflite_common_ffi/license)。开发依赖经 [sqlite3 3.9.3](https://pub.dev/packages/sqlite3)（MIT）加载系统 SQLite | 选择前者用于 Windows 测试，配置 `winsqlite3`。移动端使用原生插件，仍须在设备验证 |
| Flutter Navigator 与 [go_router 18.2.1](https://pub.dev/packages/go_router) | 两者都要在页面之外保存活动训练，返回页面时从同一控制器读数 | Navigator 随 SDK 维护。go_router 由 Flutter 团队维护，[BSD 三条款](https://pub.dev/packages/go_router/license)，适合声明式路径、重定向和深链 | [02-03](tasks/02-03.md) 已选用内置 Navigator 验证返回与跨页继续 |

### 启动及数据流

1. [入口](../lib/main.dart)调用移动端工厂打开应用私有目录的 `purerep.db`。[StorageGate](../lib/storage_gate.dart) 在启动期间显示品牌，完成恢复后通过 `WorkoutScope` 提供控制器。打开失败则暂停写入，提供重试，界面不展示底层路径或 SQL。
2. [WorkoutController](../lib/training/workout_controller.dart) 负责串行提交与恢复。提交中再次提交返回 `busy`。成功后重读最新活动训练，ID 或版本改变才通知界面。读取失败保留已有快照，允许原命令重试。控制器销毁后不再触发通知。
3. [WorkoutRepository](../lib/training/workout_repository.dart) 定义输入、回执及冲突。[SQLite 实现](../lib/data/sqlite_workout_repository.dart) 处理持久化和重试。[数据库入口](../lib/data/workout_database.dart) 拥有结构校验与版本升级。界面无须自行拼装 SQL、进行升级或判断数据库异常。
4. Android 显式关闭应用自动备份。迁移至其他设备、iOS 系统备份行为及显式导入导出在对应任务复核。此阶段没有实现业务页面、自动云同步或用户文件导入。

## 02-03 导航、主题和国际化

按 [D17](DECISIONS.md) 使用 Flutter 内置 Navigator。三页加一次训练只需要一层返回栈。当前没有需要重定向的深链，不再引入路由库。

| 操作 | 状态和结果 |
| --- | --- |
| 冷启动 | [应用入口](../lib/main.dart)打开私有数据库。`MaterialApp.builder` 把 [StorageGate](../lib/storage_gate.dart) 放在 Navigator 之上。读取完成前只显示品牌。失败时隐藏所有入口，显示保护提示和重试。成功后所有路由共享一个 WorkoutScope |
| 切页和返回 | [主界面](../lib/ui/app_shell.dart)用 IndexedStack 保留三个页面的滚动位置。计划和我的接到系统返回时回到训练首页。训练首页的返回交给平台 |
| 开始和最小化 | 选上肢 A 或下肢 A 时，先在应用级 ValueNotifier 中保存训练日与勾选集合，再打开 `/sample`。连续触摸只入栈一次。训练页收起底栏。系统返回或顶部箭头回到来源页，三个主页面共用继续条 |
| 恢复和结束 | 继续时按同一对象恢复训练日与勾选。结束示例才清除该对象，重启时示例自然失效。SQLite 中若有未完成训练，只在首页提示已恢复，示例操作不调用仓储。真实组记录与恢复入口另按 [03-03](tasks/03-03.md) 验收 |
| 显示偏好 | [显示页](../lib/ui/display_page.dart)更新运行期偏好。默认中文、跟随系统、kg、年-月-日。明暗主题共用[设计取值](../assets/ui/tokens.css)。[显示转换](../lib/ui/preferences.dart)直接从原始 Weight 换算，日期基于固定的开始日文本，切换格式不重新计算时区 |

### 文案、依赖和资源

- [中文](../lib/l10n/app_zh.arb)与[英文](../lib/l10n/app_en.arb)为文案源，参数类型在英文模板中定义。按 [l10n.yaml](../l10n.yaml) 运行 `flutter gen-l10n`。将[生成目录](../lib/l10n/generated/)与文案一同提交，避免没有生成文件时无法分析。生成代码不手改。
- 依赖以 [pubspec.lock](../pubspec.lock) 锁定的版本为准。Flutter SDK 自带 `flutter_localizations`。Flutter 团队维护 [material_ui 1.14.0](https://pub.dev/packages/material_ui/versions/1.14.0) 及其间接依赖 [cupertino_ui 1.1.8](https://pub.dev/packages/cupertino_ui/versions/1.1.8)。Dart 团队维护 [intl 0.20.3](https://pub.dev/packages/intl/versions/0.20.3)。均随 SDK 或包提供 BSD 三条款许可。本次按本机锁定包的仓库、问题跟踪和许可文件核对，升级后重新生成文案并回归中英文界面。
- 使用系统字体。Material Icons 由 Google 提供，通过 Flutter SDK 的 `uses-material-design` 打包，随附 `materialicons_license.txt` 标明 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。保留图标来源和授权说明，公开前复核再分发材料。
- [品牌图形](../assets/brand/README.md)与[原创器械源稿](../assets/prototype/art/)沿用设计阶段成果。[导出脚本](../tools/export-equipment.cjs)通过本机 Node、Playwright 和 Chrome 离线输出四张[透明 PNG](../assets/equipment/)。它们随应用打包。运行和构建应用无需浏览器。

## 后续模块职责

按用户操作划分责任。各期实现以 [核心原型](tasks/01-03.md) 与本期已确认的决策为依据。

| 责任范围 | 负责的操作 | 需要守住的边界 |
| --- | --- | --- |
| 界面与导航 | 训练、计划、我的，主题、语言与输入反馈 | 列表与专注模式呈现同一份训练状态 |
| 计划与动作 | 编辑计划、选择分化、轮换 A/B、查询或自建动作 | 清楚区分计划模板、历史表现和本次实际值 |
| 训练与计时 | 开始、勾组、撤销、自动保存、恢复、结束和休息倒计时 | 临时换动作默认只改本次，提醒不可用时仍能记录 |
| 历史与分析 | 查询已完成训练，生成总结、日历、统计和纪录 | 基础历史由 [04-01](tasks/04-01.md) 提前支撑 v0.3，进阶建议可关闭，重量由用户决定 |
| 本地存储与数据交换 | 保存、读取、升级、备份、导出和导入 | 计划分享与完整备份分开处理，保护个人历史 |
| 平台与内容 | 通知、锁屏、计划库更新和教学媒体下载 | 区分设备能力、用户授权和网络可用性，下载失败不影响本地记录 |

## 如何交接一次操作

业务与数据岗先定义输入、结果和异常，体验与界面岗确认用户能看见什么、如何继续操作。总控协调分歧并分配共享文件的唯一编辑人。独立测试岗先写场景，再验证交付。

以 [勾选一组](tasks/03-03.md) 为例，建议在开发前约定以下行为。

1. **输入**包含本次训练、动作、目标组及用户确认的重量、单位和次数。区分上次记录的预填值与本次完成状态。
2. **成功**后能读回该组。若动作已开启自动休息，按 [计时规则](tasks/03-04.md) 启动倒计时。
3. **异常**覆盖快速重复点击、保存失败和进程中断。界面应能分辨已保存和待处理的内容。重试与恢复应避免重复记录，保存失败时保留输入并显示重试，写入成功后才启动休息。
4. **验收**记录重现步骤、恢复前后组数与数值、测试结果。发现数据丢失、核心流程失败或缺少关键验收证据时，独立测试岗暂停通过，原负责人修复或补证，测试岗按[验收规则](QA.md)复测。

## 待决策与验证

| 任务 | 要回答的问题 | 决策依据 |
| --- | --- | --- |
| [03-03](tasks/03-03.md) | 如何从运行期示例过渡到真实训练？ | 让继续条与训练页面绑定同一持久化快照，复测最小化、强退、重复保存、恢复和一次性结束 |
| [05-04](tasks/05-04.md)、[07-01](tasks/07-01.md) | Android 通知栏和 iOS 灵动岛可支持哪些休息计时操作？ | 按设备和系统记录前后台、锁屏、拒绝权限及不支持时的行为，真机验证后再定支持范围 |

重大架构或兼容性取舍由总控汇总给产品负责人确认，结论写入 [决策记录](DECISIONS.md)。开放源代码的具体协议及对外发布仍待另行决定。
