---
name: release-game
description: 将 SakuraGame 工作区当前开发的 Flutter 游戏打包成安卓 APK、iOS IPA、MacOS 应用、Windows 客户端或 Bilibili Toy Web 项目和 ZIP。用于导出单个游戏的本地 Release 产物，按项目保存到 Releases 目录并提示缺失的签名材料。仅在用户明确要求时为 Toy 包接入排行榜或包月充电，两项独立判断。
---

# 打包游戏 Release 版

## 1. 确定平台

用户已指定平台时沿用指定平台。未指定时先向用户提出单选题「这次要打包到哪个平台？」。依次提供 **安卓、iOS、MacOS、Windows、Bilibili Toy** 五个选项。等待用户回答后再检查环境、读取工程或运行脚本。不要默认选择或一次构建全部平台。

| 选项 | `--platform` | 本地产物 |
| --- | --- | --- |
| 安卓 | `android` | 正式签名的 APK |
| iOS | `ios` | 按分发描述文件导出的 IPA |
| MacOS | `macos` | Developer ID 签名的 .app，未公证 |
| Windows | `windows` | ZIP，含已签名的 EXE、DLL 和 data 等运行文件 |
| Bilibili Toy | `toy` | 编译后的 `web/` 目录及同内容的 ZIP，根目录含 `index.html`，使用相对资源路径 |

## 2. 确定工程和签名

在仓库根目录阅读 [Deployment.md 的环境与工具版本](../../Deployment.md#环境与工具版本)，确认 Python、Flutter 和所选平台的工具链。打包对象是 `project/game/`，兼容旧版 `project/apps/game/`。按[临时目录占用与清理](../../AGENTS.md#临时目录占用与清理)登记本次打包，脚本在 `Tools/Agent/` 下复制临时工程，保留 Dart workspace 和本地包依赖，退出时清理副本。

按[基础插件强制要求](../plan-game/references/plugins.md#基础插件强制要求)核对所选工程的清单和接入。缺项时说明并交回策划或实现补齐，不在打包副本中绕过。

读取 [策划清单](../plan-game/references/plan-contract.md#manifestjson) 中的 `project/plans/manifest.json`。包名为 `com.sakuragame.xxx`，后缀由字母 `g`、去掉连字符的 `projectSlug` 前 28 个字符、原始 slug 的 SHA-256 前 12 位十六进制组成。默认使用当前工程清单值。重做尚未发布时沿用原值，发布后从[同步过标识的归档](../publish-game/SKILL.md#4-清理并归档)取出的工程使用新值。同一发布版本跨平台打包时保持一致，不从目录名推断或预先生成新标识。清单或标识缺失时，向用户询问该游戏的唯一标识，通过 `--project-slug` 传入。标识只含小写字母、数字和连字符，不要共用模板名 `game`。

安卓将包名写入 applicationId，Apple 平台写入 Runner 的 Release Bundle ID，Windows 用作可执行文件名和内部产品标识，Toy 用作 Web 清单中的相对 ID 和压缩包名。脚本会在构建前打印完整包名。

只准备所选平台需要的材料。签名缺失、失效或有多个匹配项时，明确告知用户平台、包名、缺少的材料或需指定的选项，等待用户补齐后再继续。不要退回调试签名或交付未签名包。只询问文件路径或公开标识，密码和私钥留在用户本机。

- **安卓**需要 Android SDK 和 JDK。默认读取 `project/game/android/key.properties`，也可用 `--android-key-properties` 指向工程外的配置文件。需要 `storeFile`、`storePassword`、`keyAlias`、`keyPassword`。相对密钥库路径以该配置文件所在目录为准。不要自动借用游戏库客户端的密钥。
- **iOS** 需要 Mac、Xcode、钥匙串中的 Apple Distribution 证书及私钥，以及已安装且匹配包名和证书的分发描述文件（`.mobileprovision`）。多个匹配项时用环境变量 `SAKURA_IOS_PROFILE_UUID` 和 `SAKURA_APPLE_CERT_SHA1` 指定描述文件 UUID 和证书指纹。按描述文件类型导出 App Store Connect、Ad Hoc 或企业分发包。
- **MacOS** 需要 Mac、Xcode 和钥匙串中的 Developer ID Application 证书及私钥。多个证书时设置 `SAKURA_APPLE_CERT_SHA1`。
- **Windows** 需要 Windows 主机、Visual Studio 的 C++ 桌面开发工具和 PATH 中的 Windows SDK SignTool。将代码签名证书及私钥导入当前用户的个人证书库，设置 `SAKURA_WINDOWS_CERT_SHA1` 为证书的 SHA-1 指纹。签名摘要使用 SHA-256。
- **Bilibili Toy** 无需原生签名或平台登录。仅在本地导出 Web 项目和 ZIP，不上传、预览或提交审核。

## 3. Bilibili Toy 发布适配（仅 toy）

仅在选择 `--platform toy` 时读取仓库的 [Templates/SDK/bilibiliToy/](../../Templates/SDK/bilibiliToy/README.md)，先查阅[安全区组件](../../Templates/SDK/bilibiliToy/lib/toy/safe_area.dart)、[入口示例](../../Templates/SDK/bilibiliToy/example/main.dart)和[打包脚本](../../Templates/SDK/bilibiliToy/toy_web.py)。普通游戏模板、游戏库和原生端均无需接入。

1. **准备独立发布副本。** 在 `Tools/Agent/` 下为本次打包创建独立工作区，保留 `project/` 的目录结构、本地依赖和策划清单。首次打包使用当前工程副本。更新已有 Toy 时核对原 slug、包名、发布记录和源码补丁，在对应归档的副本上应用上一版 `toy-source.patch`（如有），保留游戏独有的菜单和资源调整。不要修改公共模板、在用的 `project/` 或旧发布包。
2. **适配游戏前景。** 按 [SDK 接入说明](../../Templates/SDK/bilibiliToy/README.md#接入游戏前景)在独立副本中调整布局和命中逻辑。让 `ToySafeArea` 包住菜单、HUD 和触控控件，背景与相机保持全屏。脚本负责提供组件，不会自动判断哪个控件是前景，也不会替换游戏入口。
3. **判断是否接入排行榜。** 仅在用户明确要求为该 Toy 接入排行榜时执行下方[排行榜适配](#排行榜适配)。只要求打包、游戏有分数或示例中有榜单都不触发接入。未要求时不主动询问，不新增入口、上报或查询。更新旧包时保留已有功能，遵循用户明确的变更要求。
4. **判断是否接入充电。** 仅在用户明确要求为该 Toy 接入 B 站充电时执行下方[充电适配](#充电适配)。仅要求打包、接入排行榜、游戏有付费内容、游戏内电量机制或示例含充电按钮都不触发。未要求时不主动询问，不新增入口、查询、订阅、收银台调用或权益限制。更新时保留已有接入，按用户明确要求变更或移除。
5. **构建。** 按第 4 节运行脚本，指定 `--platform toy --workspace <独立工作区根目录> --output-dir Releases`。SDK 始终从脚本所在仓库读取。脚本在临时构建副本中复制 `lib/toy/`、启用 `BILIBILI_TOY=true`、嵌入[网页桥接](../../Templates/SDK/bilibiliToy/assets/toy-safe-area.js)，检查编译产物并处理着色器。若旧补丁带有不同版本的 SDK，先核对并合并定制改动，再从独立副本中移除已确认可替换的旧 SDK。缺少前景接入时修正副本后重建。
6. **验证后交付。** 比较零边距、非对称边距（例如 844 × 390 下左 54、上 48、右 18、下 26）、运行中切换、旋转恢复和无 SDK 的画面。实测主要菜单、指南、开局、暂停和触控命中，检查背景铺满、无裁切、准星与投影对齐。用测试端替身时只在浏览器测试中替换 SDK，不能带入包内。保留截图并标明模拟和真机范围。核对 ZIP 和 web 文件逐项一致，只将独立副本中的游戏改动（排除公共 SDK 文件）以可重放的 `toy-source.patch` 随发布记录保存到本次目录，放在 ZIP 外。用户要求上传时另按 `toy` 技能预检、预览和提交。

### 排行榜适配

仅在独立发布副本中按 [SDK 排行榜说明](../../Templates/SDK/bilibiliToy/README.md#接入排行榜)使用 [ToyLeaderboard](../../Templates/SDK/bilibiliToy/lib/toy/leaderboard.dart)。打包脚本只提供 SDK，游戏需接入真实结算事件和界面。

- **选择排名指标。** 优先采用用户指定的规则。否则对照 `project/plans/game-design.md` 和实际胜负、结算代码，选最能体现核心目标且可公平比较的成绩。街机可比单局得分，生存可比存活时长，竞速只统计完赛用时。没有可比较的成绩且无法从玩法推断时，先向用户确认排名依据。
- **统一计分。** Toy 按整数从高到低排名。用时、步数越少越好的玩法可上传负值，榜单和个人名次旁还原为正值及原单位。按实际范围选择精度并检查 SDK 上下限。不可比的模式或难度分榜或只选主模式。更新沿用已有榜位、单位和换算规则，避免混入不可比的历史成绩。
- **接入结算与界面。** 每局有效结算对每个适用榜位只调用一次 `submitScore`，重开、返回结算页或组件重建不能重复提交。在菜单或结算页沿用游戏风格提供安全区内的入口。打开或手动刷新时用 `getRankList` 或 `getRankInfo` 读榜，按相同榜位和周期单独调用 `getMyRank`，用 `ranked` 判断是否上榜。游客可看榜。未登录、限流或 SDK 不可用时保留本地结算和重玩操作，不自动清分。
- **构建后验证。** 在浏览器中用模拟 SDK 从实际游玩走到结算、查看榜单和重玩。核对上报次数、两组不同成绩的排序与显示、个人名次、空榜和异常回退。不得用真实玩家数据做写入或清除测试。随发布记录写明榜位、指标、单位、换算和提交时机，交付时说明入口、计分规则及验证范围。

### 充电适配

仅在独立发布副本中按 [SDK 充电说明](../../Templates/SDK/bilibiliToy/README.md#接入充电)使用 [ToyCharge](../../Templates/SDK/bilibiliToy/lib/toy/charge.dart)。脚本提供接口，游戏负责接入界面和状态变化。

- **确定档位和用途。** 按用户要求或该 Toy 已确认的发布记录选择包月档位，金额不明确时只补问所需档位。将元准确转成整数分，查询和收银台用同一 `minPrice`。不得套用示例金额。只说支持作者时提供自愿充电与致谢，保持原玩法。仅要求查询时不加收银台。只有用户明确指定权益时才调整相应内容，不自行设置付费门槛。
- **接入游戏。** 在菜单或结算页安全区内标明包月金额和用途。玩家打开相关界面时用 `getChargeUnlock` 查询并复用结果。只有 `unlocked == false` 时引导充电。玩家主动点击「去充电」时直接调用 `openChargePanel`，防止连点，不预先等待异步操作，不自动弹出、重试或拼接支付链接。
- **确认结果。** 首次查询后订阅 `onChargeUnlockChange`，离开时取消。通知只对应最近查询的档位。只在 `unlocked == true` 时确认达标，打开或关闭收银台不发奖励。取消、未登录、拒绝授权、限流、预览环境或 SDK 缺失时保留游戏进度和基础玩法，允许手动刷新，不轮询、不整页重载。
- **构建后验证。** 浏览器模拟 SDK，核对金额、点击次数、取消后状态不变、返回后达标、异常回退和离开后取消订阅。不得使用真实扣款验证。随发布记录写明入口、档位（分）、权益、模拟验证范围和未验证的真机行为。

## 4. 构建与交付

将下例中的 `android` 换成用户选择的平台参数。在仓库根目录运行，Windows 可用 `py -3` 代替 `python3`。

```sh
python3 -B Skills/release-game/scripts/release_game.py --platform android
```

用户在终端直接运行脚本时可省略 `--platform`，脚本会显示相同的五项菜单。可用 `--workspace` 指定包含 `project/` 的工作区根目录。

构建成功后，将本次产物保存到仓库根目录下的 `Releases/<projectSlug>/<平台参数>/<时间戳>/`。项目目录名取自清单的 `projectSlug`，传入 `--project-slug` 时使用该值。每次构建独立保存。脚本默认输出到工作区下的 `Releases/`。使用独立发布副本时，从仓库根目录传入 `--output-dir Releases`，确保产物保存在仓库中。用户指定其他输出位置时，改用该路径并保留其下的目录结构。

交付前核对本次目录中的产物。原生平台应有以完整包名命名的 APK、IPA、.app 或 Windows ZIP。Bilibili Toy 应同时有 `web/index.html`、配套资源和 `<包名>.zip`。向用户报告所选平台、完整包名、签名情况和本次产物的绝对路径，Toy 同时列出 Web 目录和 ZIP 的路径。失败时说明失败步骤和缺失项，不引用旧包。此技能只做本地构建，不安装、不发布到 GameHub，也不归档或替换工作工程。
