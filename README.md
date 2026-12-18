# PureRep

一款为力量训练设计的离线记录应用。先让作者能在 Android 真机上完成一次日常训练、恢复中断的记录并回看历史，长期维护 Android 与 iOS。

**训练 · 计划 · 我的** 是三个主入口。目标是免费、无广告、无需账号，不限制计划数或历史查询。技术方向为 Flutter、Dart 和 SQLite。

## 从这里接手

- [当前进度](docs/PROGRESS.md)记录已完成的工作、证据和下一项待启动任务。
- [路线图与任务卡](docs/ROADMAP.md)按目标版本和依赖安排各项交付。
- [四岗协作规则](AGENTS.md)说明用户如何启动任务，以及总控、体验与界面、业务与数据、独立测试如何交接。

| 想了解的内容 | 入口 |
|---|---|
| 训练体验与设计边界 | [产品需求](docs/PRD.md) · [设计说明](docs/DESIGN.md) |
| 品牌与组件 | [B 双片 P](assets/brand/README.md) · [UI 规范](assets/ui/README.md) · [交互预览](assets/ui/preview.html) |
| 核心交互原型 | [训练、计划与我的](assets/prototype/index.html) · [四分化与使用说明](assets/prototype/README.md) · [走查证据](docs/QA.md) |
| 技术方向与数据保护 | [架构](docs/ARCHITECTURE.md) · [数据库与迁移](docs/DATABASE.md) |
| 已定选择与未决事项 | [决策记录](docs/DECISIONS.md) · [待办](docs/BACKLOG.md) |
| 如何判定任务完成 | [验收规则与记录](docs/QA.md) · [变更记录](CHANGELOG.md) |

当前 Flutter 工程已接入本地 SQLite。启动时打开数据库并恢复未完成训练，界面仍为双片 P 和 PureRep 字标。打开失败会暂停写入并提供重试。可查看 Android 7.0 模拟器的[浅色首屏](docs/evidence/02-01/android-light.png)与[深色首屏](docs/evidence/02-01/android-dark.png)。训练、计划和四分化流程可通过[浏览器原型](assets/prototype/index.html)体验。原型使用合成数据。开源时间与许可证待确认。

## 运行 Flutter 工程

在仓库根目录操作。基线使用 Flutter 3.50.3 稳定版（含 Dart 3.14.3），Android 与 iOS 开发标识均为 `dev.purerep.app`。支持范围和工具清单见 [02-01](docs/tasks/02-01.md)。

新环境从 [Flutter SDK 归档](https://docs.flutter.dev/install/archive)安装对应版本，将 `flutter/bin` 加入 PATH。Android 端按[官方配置步骤](https://docs.flutter.dev/platform-integration/android/setup)准备 JDK 17、Android SDK Platform 36、Build Tools 36.0.0、Platform Tools、命令行工具和 NDK 28.2.13676358。按需阅读并接受所需组件的许可。首次构建需要联网获取 Gradle 及依赖。

建议先用 Android Studio 的 SDK Manager 安装指定版本的 NDK。Windows 的 Command-line Tools 24.0 如果自动安装时出现 `Package ndk not found`，可在设置好 `ANDROID_HOME` 后用 PowerShell 运行以下命令。引号保留完整包名。

```powershell
& "$env:ANDROID_HOME\cmdline-tools\latest\bin\android.exe" --no-metrics "--sdk=$env:ANDROID_HOME" sdk install "ndk;28.2.13676358"
```

本机如已有此次安装的 `.tooling`，在 PowerShell 中先执行下行命令即可使用隔离的 Flutter、Android SDK 和缓存。该脚本只影响当前会话。使用系统 SDK 时跳过此步。

```powershell
. .\tools\use-local-sdk.ps1
```

如果下载 Flutter 引擎时连接反复超时，可按 [Flutter 镜像指南](https://docs.flutter.dev/community/china)确认信任的下载源。本次在 PowerShell 里临时设置了 `$env:FLUTTER_STORAGE_BASE_URL = 'https://storage.flutter-io.cn'`。仅网络受限时按需使用，关闭该会话后失效。

### 基础检查

```sh
flutter --no-version-check --version
dart --version
flutter doctor -v
flutter pub get
dart format --output=none --set-exit-if-changed lib test tool
flutter analyze
flutter test
```

[训练读写测试](test/workout_test.dart)和[迁移测试](test/migration_test.dart)会在独立临时目录生成合成文件库。Windows 使用系统的 `winsqlite3.dll`，其他桌面系统需有可加载的 SQLite 动态库。应用内的数据库由 sqflite 访问。

### Android 调试启动

最低 Android 7.0（API 24）。启动一个支持的 Android 虚拟设备，或连接已授权 USB 调试的测试手机。本机已准备的模拟器名为 `PureRep_API_24`，可先执行 `flutter emulators --launch PureRep_API_24`。等待系统启动完成。

```sh
flutter devices
flutter build apk --debug
flutter run --debug -d <设备ID>
```

将最后一行的 `<设备ID>` 替换为设备列表中的 Android 目标。调试包位于 `build/app/outputs/flutter-apk/app-debug.apk`。看到品牌首屏后按 `q` 退出，再从设备桌面的 PureRep 图标打开，核对两次启动结果。工程没有配置发布签名。

### 可选的 Android 强退测试

在专用测试设备上使用[隔离测试入口](tool/storage_probe.dart)，每轮使用新的 8 至 32 位小写字母或数字标记。该入口与正常应用共用包名，只操作本轮的 `probe-标记.db`，不打开 `purerep.db`。以下为仅接入一台 USB 测试机时的 PowerShell 示例。

```powershell
$tag = [guid]::NewGuid().ToString('N').Substring(0,12)
flutter build apk --debug --target tool/storage_probe.dart "--dart-define=PUREREP_PROBE=$tag"
adb -d install -r -t build/app/outputs/flutter-apk/app-debug.apk
adb -d shell am start -W -n dev.purerep.app/.MainActivity
adb -d logcat -d "--pid=$(adb -d shell pidof dev.purerep.app)" | Select-String PUREREP_PROBE
```

等到日志出现 `PUREREP_PROBE_COMMITTED`，再执行 `adb -d shell am force-stop dev.purerep.app`。重新执行上述启动和日志命令，看到 `PUREREP_PROBE_RESTORED_AND_CLEANED` 表示顺序、完成状态、重复保存和结束检查通过，且已清理样例库。最后用 `flutter build apk --debug --target lib/main.dart` 重建正常包，重新执行上面的安装及启动命令。不要将测试入口构建的 APK 用于日常使用。

### iOS 构建条件

最低 iOS 15.0。在配备 Xcode、命令行工具和 iOS 模拟器运行时的 Mac 上按 [Flutter iOS 配置说明](https://docs.flutter.dev/platform-integration/ios/setup)准备环境，按插件要求安装 CocoaPods。执行上述基础检查后，启动模拟器，运行 `flutter build ios --simulator --debug` 和 `flutter run -d <模拟器ID>`。从 `ios/Runner.xcworkspace` 运行 RunnerTests。

真机还需在 Xcode 配置开发团队、可注册的标识和签名，完成信任与适用的开发者模式设置。开发标识能否注册须另行确认。Windows 本轮仅核对 iOS 工程文件与图标，未编译或启动 iOS 应用。
