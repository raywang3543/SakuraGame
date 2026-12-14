---
name: release-game
description: 将 SakuraGame 工作区当前开发的 Flutter 游戏打包成安卓 APK、iOS IPA、MacOS 应用、Windows 客户端或 Bilibili Toy Web 项目和 ZIP。用于导出单个游戏的本地 Release 产物，按项目保存到 Releases 目录并提示缺失的签名材料。
---

# 打包游戏 Release 版

## 1. 先询问平台

调用技能后的第一步，向用户提出单选题「这次要打包到哪个平台？」。依次提供 **安卓、iOS、MacOS、Windows、Bilibili Toy** 五个选项。等待用户回答后再检查环境、读取工程或运行脚本。不要默认选择或一次构建全部平台。

| 选项 | `--platform` | 本地产物 |
| --- | --- | --- |
| 安卓 | `android` | 正式签名的 APK |
| iOS | `ios` | 按分发描述文件导出的 IPA |
| MacOS | `macos` | Developer ID 签名的 .app，未公证 |
| Windows | `windows` | ZIP，含已签名的 EXE、DLL 和 data 等运行文件 |
| Bilibili Toy | `toy` | 编译后的 `web/` 目录及同内容的 ZIP，根目录含 `index.html`，使用相对资源路径 |

## 2. 确定工程和签名

在仓库根目录阅读 [Deployment.md 的环境与工具版本](../../Deployment.md#环境与工具版本)，确认 Python、Flutter 和所选平台的工具链。打包对象是 `project/game/`，兼容旧版 `project/apps/game/`。脚本在 `Tools/Agent/` 下复制临时工程，保留 Dart workspace 和本地包依赖，退出时清理副本。

读取 [策划清单](../plan-game/references/plan-contract.md#manifestjson) 中的 `project/plans/manifest.json`。包名为 `com.sakuragame.xxx`，后缀由字母 `g`、去掉连字符的 `projectSlug` 前 28 个字符、原始 slug 的 SHA-256 前 12 位十六进制组成。不同游戏使用不同 slug，同一游戏更新和跨平台构建时保持不变。清单或标识缺失时，向用户询问该游戏的唯一标识，通过 `--project-slug` 传入。标识只含小写字母、数字和连字符，不要共用模板名 `game`。

安卓将包名写入 applicationId，Apple 平台写入 Runner 的 Release Bundle ID，Windows 用作可执行文件名和内部产品标识，Toy 用作 Web 清单中的相对 ID 和压缩包名。脚本会在构建前打印完整包名。

只准备所选平台需要的材料。签名缺失、失效或有多个匹配项时，明确告知用户平台、包名、缺少的材料或需指定的选项，等待用户补齐后再继续。不要退回调试签名或交付未签名包。只询问文件路径或公开标识，密码和私钥留在用户本机。

- **安卓**需要 Android SDK 和 JDK。默认读取 `project/game/android/key.properties`，也可用 `--android-key-properties` 指向工程外的配置文件。需要 `storeFile`、`storePassword`、`keyAlias`、`keyPassword`。相对密钥库路径以该配置文件所在目录为准。不要自动借用游戏库客户端的密钥。
- **iOS** 需要 Mac、Xcode、钥匙串中的 Apple Distribution 证书及私钥，以及已安装且匹配包名和证书的分发描述文件（`.mobileprovision`）。多个匹配项时用环境变量 `SAKURA_IOS_PROFILE_UUID` 和 `SAKURA_APPLE_CERT_SHA1` 指定描述文件 UUID 和证书指纹。按描述文件类型导出 App Store Connect、Ad Hoc 或企业分发包。
- **MacOS** 需要 Mac、Xcode 和钥匙串中的 Developer ID Application 证书及私钥。多个证书时设置 `SAKURA_APPLE_CERT_SHA1`。
- **Windows** 需要 Windows 主机、Visual Studio 的 C++ 桌面开发工具和 PATH 中的 Windows SDK SignTool。将代码签名证书及私钥导入当前用户的个人证书库，设置 `SAKURA_WINDOWS_CERT_SHA1` 为证书的 SHA-1 指纹。签名摘要使用 SHA-256。
- **Bilibili Toy** 无需原生签名或平台登录。仅在本地导出 Web 项目和 ZIP，不上传、预览或提交审核。

## 3. 构建与交付

将下例中的 `android` 换成用户选择的平台参数。在仓库根目录运行，Windows 可用 `py -3` 代替 `python3`。

```sh
python3 -B Skills/release-game/scripts/release_game.py --platform android
```

用户在终端直接运行脚本时可省略 `--platform`，脚本会显示相同的五项菜单。可用 `--workspace` 指定仓库根目录。

构建成功后，将本次产物保存到仓库根目录下的 `Releases/<projectSlug>/<平台参数>/<时间戳>/`。项目目录名取自清单的 `projectSlug`，传入 `--project-slug` 时使用该值。每次构建独立保存。仅在用户明确指定其他输出位置时，使用 `--output-dir` 替换 `Releases/` 根目录，保留其下的目录结构。

交付前核对本次目录中的产物。原生平台应有以完整包名命名的 APK、IPA、.app 或 Windows ZIP。Bilibili Toy 应同时有 `web/index.html`、配套资源和 `<包名>.zip`。向用户报告所选平台、完整包名、签名情况和本次产物的绝对路径，Toy 同时列出 Web 目录和 ZIP 的路径。失败时说明失败步骤和缺失项，不引用旧包。此技能只做本地构建，不安装、不发布到 GameService，也不归档或替换工作工程。
