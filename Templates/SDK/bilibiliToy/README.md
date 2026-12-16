# Bilibili Toy 发布适配

[release-game](../../../Skills/release-game/SKILL.md) 只在打包 Toy 时读取本目录。这里保存 SakuraGame 的适配代码，官方 SDK 由[网页桥接](assets/toy-safe-area.js)在运行时异步加载。平台接口参见 [Toy SDK 安全区说明](https://www.bilibili.com/toy/publish/sdk#safe-area)。

## 接入游戏前景

1. 在独立发布副本中参考 [example/main.dart](example/main.dart) 修改游戏。示例按放入 Flutter 应用的 `lib/main.dart` 编写，仅供演示。保留实际游戏入口，在使用前景组件的文件中按相对路径导入 [toy/safe_area.dart](lib/toy/safe_area.dart)。
2. 将全屏背景、3D 相机、全屏遮罩和世界特效放在外层。用 `ToySafeArea(builder: (context, insets) => ...)` 包住菜单、指南、弹窗、HUD、虚拟按钮与摇杆。组件已扣除四边空间，内部用 `LayoutBuilder` 的实际约束布局，避免重复添加边距。需要逻辑画布时对可用宽高等比缩放。
3. Flutter 控件使用局部触点。直接读取 DOM 坐标时先减左上偏移，再除以界面缩放，绘制与命中共用同一变换。全屏相机投影、准星和世界标记按完整视口计算，再转为局部坐标。横竖屏切换和边距变化时重算。

[打包脚本](toy_web.py) 将 [lib/toy/](lib/toy/) 复制到临时 Flutter 应用的同名目录。若要在构建前单独分析或调试，可先将该目录复制到独立发布副本，调试 Web 时使用 `--dart-define=BILIBILI_TOY=true`，实际桥接验证使用脚本生成的 Web 包。不要把这些公共文件写入游戏补丁。

## 运行与构建检查

- 桥接启动时读取 `getContainerState()`，通过 `onContainerChange` 更新，页面触发 `pagehide` 时取消订阅，`pageshow` 后重连。四边均为 CSS 像素，零值有效，无需再减胶囊高度或除以 DPR。SDK 不可用时回退到 Flutter 的 `MediaQuery.padding`。
- 打包时检测重复引入 SDK 和编译产物缺失桥接引用，处理子目录资源路径、入口大小、Flutter Scene 着色器扩展名及其索引。
- 在仓库根目录运行以下回归测试。

```sh
python3 -B -m unittest discover -s Skills/release-game/tests
python3 -B -m unittest discover -s Templates/SDK/bilibiliToy/tests
node --test Templates/SDK/bilibiliToy/tests/toy-safe-area.test.mjs
```
