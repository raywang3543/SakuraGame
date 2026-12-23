# GameSteam 发布适配

[English](README.md)

Flutter 桌面游戏的 Steam 接入层，基于 `flutter_steamworks 0.0.4`。支持 Windows x64 和 macOS。提供一次初始化、读取 Steam 实际 AppID、账号在线状态、用户 ID、回调轮询、成就查询和提交。每个进程只使用一个 AppID。

## 用 release-game 打包

[release-game](../../../Skills/release-game/SKILL.md) 只在选择 Steam 目标时加载[打包脚本](steam_release.py)。脚本从仓库读取本 SDK，将 `pubspec.yaml`、`lib/` 和[启动入口](tool/steam_main.dart.in)放入临时工程，通过 `STEAM_APP_ID` 传入 AppID。启动入口调用游戏原有的 `main()` 或 `main(List<String>)`。如果游戏尚未请求连接同一个 AppID，入口会异步连接 Steam。已在启动时接入的游戏自行输出诊断信息。原工程、公共模板和普通桌面打包流程保持不变。

在仓库根目录执行。默认工程为 `project/game/`，包名来自 `project/plans/manifest.json` 的 `projectSlug`。对归档工程，把完整工程复制到独立工作区的 `project/`，追加 `--workspace <工作区根目录> --output-dir Releases`。工作区需保留本地依赖和计划文件。打包副本需要标准的 `dependencies:` 块和可用的 `lib/game_steam_main.dart` 文件名。已接入的游戏应使用同一 AppID 和单例。自定义 Flutter 绑定或 Zone 的游戏需检查初始化顺序。

### Windows x64

在 Windows x64 上安装 Visual Studio 2022 C++ 桌面工具和 Windows SDK，将 SignTool 加入 PATH。将代码签名证书及私钥导入当前用户的个人证书库。用 PowerShell 设置以下变量，按本机情况替换 DLL 路径和证书指纹。输入游戏在 Steamworks 中的十进制 AppID。

```powershell
$env:STEAM_API_DLL = 'C:\Steamworks\sdk\redistributable_bin\win64\steam_api64.dll'
$env:SAKURA_WINDOWS_CERT_SHA1 = Read-Host '证书 SHA-1 指纹'
$appId = Read-Host 'Steam AppID'
py -3 -B Skills/release-game/scripts/release_game.py --platform steam-windows --steam-app-id $appId
```

输出为 `Releases/<projectSlug>/steam-windows/<时间戳>/<包名>.zip`。脚本检查 DLL 架构和接口标记，签名并验证 EXE，将 Steam 运行库、Flutter 插件和游戏数据一同压缩。解压整个目录再运行。

### macOS

安装 Xcode 和 CocoaPods，在钥匙串中准备 Developer ID Application 证书及私钥。存在多个证书时，用 `SAKURA_APPLE_CERT_SHA1` 选择指纹。

```sh
printf 'Steam AppID > '
read -r app_id
python3 -B Skills/release-game/scripts/release_game.py --platform steam-macos --steam-app-id "$app_id"
```

输出为 `Releases/<projectSlug>/steam-macos/<时间戳>/<包名>.app`。仅在 Steam 副本中移除 App Sandbox，启用强化运行时，按 [Valve 的 macOS 要求](https://partner.steamgames.com/doc/store/application/platforms?l=schinese)设置 `disable-library-validation` 和 `allow-dyld-environment-variables` 权限。脚本检查嵌入的运行库、签名和权限。上架前另行完成 Apple 公证。脚本只在本地打包，不上传 SteamPipe。

### 验收与测试隔离

- 两个平台都须明确指定 AppID。仅在测试时使用 `--steam-app-id 480`。签名要求不变，输出目录改为 `steam-windows-test` 或 `steam-macos-test`，不要发布这些包。
- 登录 Steam，从终端启动游戏，检查 `GAME_STEAM` 输出中 `requested` 和 `actual` 均等于目标 ID，`connected`、`online` 为 true。检查主菜单、开始游戏和退出。连接失败时先检查账号、运行库、AppID 和权限。按 [Steamworks API 指南](https://partner.steamgames.com/doc/sdk/api?l=schinese)排除 `steam_appid.txt`，脚本检测到该文件时会停止。
- 默认只连接和读取状态。成就写入须由游戏显式触发。没有正式证书时可用下方独立程序做本机验证。

## 独立程序快速验证

先启动并登录 Steam。进入 [example](example)，在对应系统运行。开发测试使用 Valve 的 Spacewar（480），不会修改成就。测试时 Steam 可能对好友显示正在玩 Spacewar。

### 本机 macOS 验证

在有 Xcode 和 CocoaPods 的 Mac 上，从本包目录运行以下命令。输出路径应当尚不存在。

```sh
cd example
flutter build macos --release --dart-define=STEAM_APP_ID=480
python3 -B ../tool/prepare_test_build.py build/macos/Build/Products/Release/GameSteam.app build/check/GameSteam.app
build/check/GameSteam.app/Contents/MacOS/GameSteam
```

脚本只给新的本机测试副本重新做 ad hoc 签名并检查嵌套签名。该副本不启用 App Sandbox。游戏正常构建仍保留原有沙盒设置。正式分发请另行完成 Developer ID 签名、Apple 公证及 Steam 审核。

### 本机 Windows 验证

使用 Visual Studio 2022 的 C++ 桌面开发工作负载、Windows SDK 和 Flutter。在 [Valve SDK](https://partner.steamgames.com/doc/sdk) 中取得 `redistributable_bin/win64/steam_api64.dll`。使用含 SteamUser v023、SteamUtils v010 和 SteamUserStats v013 接口的版本。示例及《墨战》的 CMake 会将环境变量指定的 DLL 放进应用目录。在 PowerShell 从本包目录执行，替换成实际路径。

```powershell
Set-Location example
$env:STEAM_API_DLL = 'C:\Steamworks\sdk\redistributable_bin\win64\steam_api64.dll'
flutter build windows --release --dart-define=STEAM_APP_ID=480
python -B ..\tool\prepare_test_build.py build\windows\x64\runner\Release build\check
.\build\check\game_steam_tester.exe
```

保留整个 Release 目录，包括插件 DLL、data 和运行库。自有项目也可以直接把 Valve 的 DLL 放在 exe 旁。示例没有附带 Windows DLL。对初次创建的自有项目，在 flutter/generated_plugins.cmake 被引入后可给 flutter_steamworks_plugin 添加 MSVC 的 /utf-8 编译参数。

## 游戏接入

仅在游戏源码需要直接访问 Steam 时，在应用 pubspec.yaml 的 dependencies 中以 path 引入本包。调用前先执行 `WidgetsFlutterBinding.ensureInitialized()`。默认不为游戏选择 AppID，只有独立验证程序默认使用 480。

```dart
import 'package:game_steam/game_steam.dart';

Future<void> startSteam() async {
  const id = int.fromEnvironment('STEAM_APP_ID');
  if (id == 0) return;
  final client = GameSteam.instance;
  final state = await client.connect(id);
  if (!state.connected || !state.stats) return;
  if (id == 480) {
    final unlocked = client.isUnlocked('ACH_WIN_ONE_GAME');
    // null 表示读取失败。false 表示读取成功且尚未解锁。
    if (unlocked == null) return;
  }
}
```

- `connect` 合并并发初始化。重试同一个 ID 会刷新状态。切换游戏 ID 必须重启进程。只在桌面主 isolate 上调用。
- `status.identity` 包含实际用户 ID，`status.toJson()` 省略了用户 ID。在线状态表示 Steam 客户端与服务端的连接，不可作为自有服务器的身份凭证。
- 插件用原生方法通道初始化和提交成就。通过 Valve 的 C 接口读回身份、轮询回调、区分成就读取失败和未解锁。退出游戏前可调用 `stopCallbacks()`。底层插件负责在引擎销毁时关闭 SDK。
- 自有游戏可用 `await client.submitAchievement('已在后台发布的成就 API 名称')`，清除时明确传入 `clear: true`。返回 true 只表示 StoreStats 接受了提交。服务器持久化仍需用自有 AppID 在 Steam 重新登录验证。
- 运行库缺失、未登录或 AppID 不匹配时检查 `state.error`。应用与 Steam 应使用同一系统用户、同一权限级别。不要打包 steam_appid.txt。
- 本版未实现排行榜、云存档 API、联机大厅、交易或服务端验证。Web 可编译，但不应在 Web 调用 Steam。

## 测试

在仓库根目录执行 `python3 -B -m unittest discover -s Templates/SDK/GameSteam/tests` 检查打包流程。测试会模拟原生工具和签名，实机仍需单独验证。

在本包目录执行 `flutter pub get`、`dart analyze`、`flutter test -r expanded`。测试使用模拟接口，不写在线账号。

[Flutter 插件](https://pub.dev/packages/flutter_steamworks) · [Steamworks API](https://partner.steamgames.com/doc/sdk/api?l=schinese) · [Spacewar](https://partner.steamgames.com/doc/sdk/api/example)
