# PureRep · Windows 换机交接

**新机入口为 `codex/windows-handoff`。** 2026-12-21 核对时，GitHub 默认分支 `feature/01-brand` 只到品牌阶段。请用下面的命令指定分支。所有路径都以新机实际仓库为准，无须复制旧电脑的盘符、聊天记录或 Codex 技能。

## 离开旧电脑前

**先留好原手机的调试签名。** 本次确认旧项目中存在 `.tooling\android-user\debug.keystore`。这是旧项目工具脚本使用的目录。此文件不在 Git 中，最终是否匹配手机以新旧 APK 的签名证书为准。

1. 用自己掌控的加密移动存储介质离线复制该文件，保留旧机原件。仅复制这一份签名文件，避免连同整个 Android 用户目录、ADB 授权文件、数据库或工具缓存迁移。不要上传到 GitHub、网盘、聊天或工单。
2. 在新机仓库外的个人目录 `%LOCALAPPDATA%\PureRep\android-user\` 放置这份 `debug.keystore`。若同名文件已存在，先停下核对，避免覆盖其他项目使用的签名。可在两台机器上各自用 `Get-FileHash -Algorithm SHA256` 对文件做本地比对，结果不写入仓库。
3. 在新电脑完成项目还原和签名核对之前，保留旧电脑上的工程和手机应用。若暂时拿不到签名，仍可完成以下代码检查和原型走查。

## 第一段提示词 · 在新电脑复制到 Codex

在有足够空间的磁盘上建一个空目录，例如 `D:\Dev\PureRep`。用 Codex 打开该目录，将下文整段发给它。已克隆的项目可直接打开仓库。

```text
你是 PureRep · 00 项目总控，请用中文帮我在这台 Windows 电脑接手已有项目。本次只恢复开发环境并验证，不启动 03-01。

先检查当前目录、磁盘余量、Git 和 PowerShell 7。仓库是 https://github.com/lopezriley956-netizen/RepoZero.git ，必须使用 codex/windows-handoff，默认分支是旧品牌稿。若当前目录为空且适合放项目，执行以下命令（末尾的点表示当前目录）

git clone --branch codex/windows-handoff https://github.com/lopezriley956-netizen/RepoZero.git .

若已有项目先核对 origin、分支、提交和未提交改动，保护本机文件，避免重复克隆、覆盖或重置。若目录有其他文件，使用新的空子目录。

按仓库 AGENTS.md 先读 docs/PROGRESS.md、docs/DECISIONS.md、docs/ROADMAP.md 和 docs/tasks/02-03.md，再读 WINDOWS_HANDOFF.md 和 README.md。核对当前 HEAD 与远端，确认包含 9ef3fd0 和 7c9b661。按手册配置 Flutter 3.50.3、Dart 3.14.3 和 Android 工具链。优先复用现有工具，经确认后再安装缺失的大型组件。运行 pwsh -NoProfile -File .\tools\verify-windows.ps1，核对 51 项测试和 Git 状态。普通环境问题自行修复，不能完成时给出具体错误和已验证范围。

旧手机需要保留应用数据。调试签名要从旧机离线迁移，不能上传或打印密钥。签名未核对前不操作手机，不卸载、不清数据。最后简短汇报恢复结果、还缺什么和下一步建议，等我决定是否启动 03-01。
```

## 自行核验时使用的命令

只在**新建的空目录**运行克隆命令。若上一步的 Codex 已完成克隆，直接从核对分支开始。

```powershell
git clone --branch codex/windows-handoff https://github.com/lopezriley956-netizen/RepoZero.git .
git status --short --branch
git rev-parse HEAD
git ls-remote --exit-code origin refs/heads/codex/windows-handoff
git merge-base --is-ancestor 9ef3fd0 HEAD
if ($LASTEXITCODE) { throw '缺少真机补测提交' }
git merge-base --is-ancestor 7c9b661 HEAD
if ($LASTEXITCODE) { throw '缺少二分化原型提交' }
```

新克隆后本地与远端哈希应相同。两个祖先检查成功时没有输出。原历史和其他分支仍保留在 GitHub。

| 要恢复的部分 | 换机分支已包含 | 新电脑要做的事 |
| --- | --- | --- |
| 运行工程 | Flutter 源码、Android 和 iOS 工程、SQLite 结构和迁移、依赖锁和中英文文案 | 依照 [README](README.md) 安装兼容的 SDK 并恢复依赖 |
| 设计与计划 | 品牌、明暗组件、器械源稿、二分化原型 `7c9b661`、三分化和四分化 | 可直接打开 [原型](assets/prototype/index.html) 体验轮换。原型和 Flutter 的功能范围不同 |
| 交接与验证 | 24 张任务卡、已定决策、进度、验收记录、模拟器截图、合成测试 | 按 [QA](docs/QA.md) 核对。02-03 已验收，03-01 尚未启动 |
| 独立测试源码 | [02-02 的 4 份](test/independent/qa22/)和 [02-03 的 3 份](test/independent/qa23/) | 统一由 `flutter test` 发现。原 30 项加 8 项数据测试和 13 项界面等测试，共 51 项 |
| 本机专用内容 | 记录环境版本和复现步骤 | 重新获取 Flutter、Android SDK、Gradle 和 Pub 缓存。跳过旧机目录联接、构建产物、模拟器镜像、私人记录、设备日志、真机截图及签名材料 |

GitHub 备份覆盖开发工程。手机的应用私有数据库不会随克隆迁移。02-03 的示例训练不写历史，偏好只在本次运行有效。完整备份恢复由 [04-04](docs/tasks/04-04.md) 另行实现。

### 环境和检查

- 建议使用 PowerShell 7、Git for Windows、Flutter stable 3.50.3（内含 Dart 3.14.3）。将 Flutter 的 `bin` 加入 PATH。旧机 `.tooling` 中的 Flutter 和 Android SDK 是指向外置目录的联接，新机不依赖这些目录或旧机的 `tools/use-local-sdk.ps1`。
- Android 基线为 JDK 17、SDK Platform 36、Build Tools 36.0.0、Platform Tools、命令行工具和 NDK 28.2.13676358。[工具明细](docs/tasks/02-01.md)和[运行说明](README.md)保留了版本与安装入口。执行 `flutter doctor -v` 核对实际使用的 SDK 和 Java。先用真机的开发方式无需下载模拟器镜像。Windows 不执行 iOS 构建。
- 首次获取依赖需要网络。按需要在空间充足的盘中配置缓存路径。不要把代理端口、旧绝对路径或镜像地址写进共享配置。

```powershell
pwsh -NoProfile -File .\tools\verify-windows.ps1
```

[检查脚本](tools/verify-windows.ps1)执行锁定依赖还原、双语代码生成、格式检查、静态分析和全套测试。检查项失败时会停下。仅当 SDK 和依赖缓存齐备时可加 `-Offline` 让 Pub 只查缓存。脚本不开模拟器、不打包、不安装应用。看到 `All tests passed!` 后，核对 `git status --short --branch` 无意外改动。

可选浏览器复测需 Node.js、Playwright 1.62.1 和 Chrome。已安装时使用 `node tools/check-prototype.cjs` 和 `node tools/check-ui.cjs`，无需传 `--screenshots`。缺少 Playwright 时可在仓库外安装到单独目录，将该目录下的 `node_modules` 临时设为 `NODE_PATH`。只看 HTML 不需要安装这些工具。

## 第二段提示词 · 签名已离线复制后再发

```text
我已把旧机 PureRep 的 debug.keystore 离线放在新机 %LOCALAPPDATA%\PureRep\android-user 目录。只为这个项目使用它。按 WINDOWS_HANDOFF.md 检查签名，构建 lib/main.dart 调试包。只在唯一已授权的 Android 真机、应用标识 dev.purerep.app 且新旧 APK 证书匹配时，保留数据覆盖安装并验证启动。只测试合成示例，检查上肢勾选、最小化、跨页继续及中英文切换。不要输出私钥、读取私人训练记录或上传真机截图。遇到签名不符、应用缺失或设备不明确就暂停安装并告诉我。不要卸载、清数据或启动 03-01。
```

### 同一台手机的签名检查

以下命令只用于本机准备与构建。在同一个 PowerShell 会话中运行。旧签名缺失时先停止，避免在目标目录误建另一份密钥。该调试证书只用于开发。

```powershell
$profileDir = Join-Path $env:LOCALAPPDATA 'PureRep\android-user'
if (!(Test-Path -LiteralPath (Join-Path $profileDir 'debug.keystore') -PathType Leaf)) {
    throw '缺少离线迁移的调试签名'
}
$env:ANDROID_USER_HOME = $profileDir
flutter build apk --debug --no-pub --target lib/main.dart
if ($LASTEXITCODE) { throw '调试构建失败' }
```

1. 核对 Gradle 的 `signingReport` 中 debug 的 Store 路径。不要假定环境变量一定生效。检查新机上 Android SDK 的 `build-tools\36.0.0` 中的 `aapt.exe` 和 `apksigner.bat`。
2. 手机解锁并确认这台新电脑的 USB 调试授权。使用 `adb -d shell pm path dev.purerep.app` 定位已安装包，只把返回的 `base.apk` 取到仓库外的临时目录。无需读取应用数据目录。
3. 新包位于 `build\app\outputs\flutter-apk\app-debug.apk`。用 `aapt dump badging` 核对应用标识与版本，分别用 `apksigner verify --print-certs` 验证两个 APK。比较签名证书的 SHA-256，整包的 SHA-256 不能用来判断签名是否相同。
4. 若无法核实旧包、新旧签名不一致、版本回退或出现 `INSTALL_FAILED_UPDATE_INCOMPATIBLE`，保留原应用和数据。先排查目标设备、签名路径与构建配置。只有已明确授权且检查通过后，才用 `adb -d install -r -t build\app\outputs\flutter-apk\app-debug.apk` 覆盖安装。未核对前不运行自动安装命令。

参考 Android 官方的[应用签名](https://developer.android.com/studio/publish/app-signing)、[环境变量](https://developer.android.com/tools/variables)和[apksigner](https://developer.android.com/tools/apksigner)说明。

## 第三段提示词 · 环境验证后，需要开工时再发

```text
现在单独启动 PureRep · 03-01 分化训练首页。以已核验的 codex/windows-handoff 为基线，按 AGENTS.md 复用或建立任务聊天，使用独立功能分支。先核对任务卡与 D11、D12、D17，已定事项不重问。用样例验证三分化主路径、计划切换、A/B、下一次标记、无计划、重复上次和未完成恢复入口。复查约 361 dp 中文肌群名称孤字换行、切页和后台返回。保留已有上下肢与四分化原型。真实记录与完整计划管理分别留给 03-03 和 03-05。重大取舍和最终体验由我确认。独立复测、归档后正常推送到 origin 并核对远端哈希，完成后停止，不自动开始下一项。
```
