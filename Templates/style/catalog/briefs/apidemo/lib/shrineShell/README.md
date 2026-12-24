# 十片曲面拼图

在 `Templates/style/catalog/briefs/apidemo/` 运行。

```sh
flutter pub get
# 春日神社
flutter run -d macos -t lib/shrineShell/main.dart
# 复古钟楼电车站
flutter run -d macos -t lib/shrineShell/models/clocktower_tram_station/main.dart
```

在标题页点「展开切面」检查切口。效果库另有 Flutter Web 入口，可用 `flutter run -d chrome -t lib/shrineShell/main.dart` 调试。

## 操作

- 开始后十片全部打散。左拖移动，右拖或按住 Shift 拖动旋转。Q 和 E 微调选中组。触屏用「旋转」切换。拖空白处平移，滚轮缩放，「查看全部」找回画面外的碎片。
- 将相邻片拖近，观察目标轮廓。进入吸附范围松手，或靠近后短暂停留。拼好的组可以继续移动、旋转、与其他组拼接。「撤回拼合」恢复上一步的两组。
- 点左上角参考图，选择正面（电车站为街角）、背面、俯视，可放大和平移。键盘左右键切换，Esc 关闭。「原貌」可旋转完整模型，返回后保留进度。
- 点「示范拼合」演示一步。第 0、2、4、7、9 次连接分别进入风与琴、木弦、和声、笛声、合奏。撤回时相应声部淡出。

## 模型和分片

每个模型一个目录，包含专属建模代码、三组相机参数和曲面分区参数。所有模型共用 `SurfaceCutter` 和自由拼组逻辑。

### [春日神社](models/hakurei_shrine/)

神社的许可见 [LICENSE.txt](models/hakurei_shrine/LICENSE.txt)。

| 文件 | 内容 |
| --- | --- |
| model.dart | 实现 PuzzleModel、配色、相机和生成入口 |
| hall.dart | 正殿、梁柱、曲面屋顶和屋脊 |
| garden.dart | 庭院、鸟居、参道和庭院小物 |
| trees.dart | 松树和樱树 |
| partition.dart | 曲面薄片的分区参数 |

### [复古钟楼电车站](models/clocktower_tram_station/)

模型按用户提供的 `works/clocktower-tram-station/index.html` 移植。源仓库的 `NOTICE.md` 将 `works/` 中的场景排除在其 MIT 许可范围之外。这里没有打包原网页、Three.js 或原预览图。

| 文件 | 内容 |
| --- | --- |
| main.dart | 电车站独立运行入口 |
| model.dart | ClocktowerTramStation、局部坐标变换、配色和相机 |
| architecture.dart、shops.dart | 砖墙、拱窗、门、商铺、雨棚和瓦顶 |
| tower.dart | 钟楼、罗马数字钟盘、指针、角塔和尖顶 |
| tracks.dart、tram.dart | 街区地面、弯轨、架空线、车辆和停靠位置 |
| street.dart | 电话亭、站牌、路灯、桌椅、围栏和盆栽 |
| partition.dart | 七个街区分区和三个钟楼分区 |

`const ClocktowerTramStation()` 生成开场状态，钟面为 10:10。设置 `elapsedSeconds` 可在生成时选取其他时刻，例如 `const ClocktowerTramStation(elapsedSeconds: 12)`。电车沿原场景的 36 秒周期取位，车身朝向由前后轮组确定。拼图开始后模型固定，车辆整体按落脚点归片。街区底座保留外表面，切口开放。材质和装饰以 Dart 几何和共用纹理重建。

### 八个独立场景

以下入口与电车站一样可单独启动。将命令中的 `resin_harbor` 换成对应目录名即可切换场景。默认入口仍是春日神社。

```sh
flutter run -d macos -t lib/shrineShell/models/resin_harbor/main.dart
```

| 运行入口 | 原作品在 `works/` 下的路径 | 建模文件 |
| --- | --- | --- |
| [秋日树顶书店](models/autumn_treetop_bookstore/main.dart) | `autumn-treetop-bookstore/index.html` | [street.dart](models/autumn_treetop_bookstore/street.dart)、[shop.dart](models/autumn_treetop_bookstore/shop.dart)、[canopy.dart](models/autumn_treetop_bookstore/canopy.dart) |
| [行星发动机](models/planetary_engine_diorama/main.dart) | `planetary-engine-diorama/index.html` | [chassis.dart](models/planetary_engine_diorama/chassis.dart)、[reactor.dart](models/planetary_engine_diorama/reactor.dart) |
| [北极圣诞村](models/north_pole_village/main.dart) | `north-pole-village/index.html` | [village.dart](models/north_pole_village/village.dart)、[winter.dart](models/north_pole_village/winter.dart)、[sleigh.dart](models/north_pole_village/sleigh.dart) |
| [晚祷时的修道院](models/abbey_at_vespers/main.dart) | `abbey-at-vespers/index.html` | [abbey.dart](models/abbey_at_vespers/abbey.dart)、[cloister.dart](models/abbey_at_vespers/cloister.dart)、[grounds.dart](models/abbey_at_vespers/grounds.dart) |
| [烘焙坊橱窗](models/bakery_window_treats/main.dart) | `bakery-window-treats/index-sol-high.html` | [cabinet.dart](models/bakery_window_treats/cabinet.dart)、[pastries.dart](models/bakery_window_treats/pastries.dart) |
| [最后一节车厢](models/the_last_carriage/main.dart) | `the-last-carriage/index-sol.html` | [town.dart](models/the_last_carriage/town.dart)、[railway.dart](models/the_last_carriage/railway.dart)、[woodland.dart](models/the_last_carriage/woodland.dart) |
| [幽灵维多利亚庄园](models/haunted_victorian_mansion/main.dart) | `haunted-victorian-mansion/index.html` | [manor.dart](models/haunted_victorian_mansion/manor.dart)、[yard.dart](models/haunted_victorian_mansion/yard.dart) |
| [树脂港湾](models/resin_harbor/main.dart) | `resin-harbor/index-sol.html` | [coast.dart](models/resin_harbor/coast.dart)、[cottages.dart](models/resin_harbor/cottages.dart)、[pier.dart](models/resin_harbor/pier.dart) |

每个目录的 `model.dart` 负责装配场景、设置比例和参考相机，`partition.dart` 定义十个分区中心。[diorama.dart](puzzle/diorama.dart) 提供局部坐标变换、几何图元和曲面分区函数。模型在 Dart 中按固定参数和随机种子生成，运行时无需读取原网页、外部模型或截图。作品来源和许可范围见源仓库 `wise-prompt-eval/NOTICE.md`，其中 `works/` 不在该仓库的 MIT 许可范围内。

这里重建的是适合拼图的静态场景。列车、雪橇和幽灵等在拼图中保持固定姿态，原网页的动态灯光、粒子、透明折射和部分细节用共享材质、色块及简化几何表现。参考图从实际拼图模型渲染。交互、拼合反馈和音乐沿用拼图引擎。

### 新增模型

新增模型时，在 `models/<模型名>/` 中实现 [PuzzleModel](puzzle/geometry.dart)。由 `generate()` 返回三角面，通过 `field` 提供各分区的距离函数，提供三张参考图的 `cameras` 和名称。创建入口并把实例传给 `PuzzleGame(model: ...)`。当前拼图布局、进度和音乐按十片设计。更换模型时需校验十个非空分区、邻接连通性和相机取景。

[puzzle/cut.dart](puzzle/cut.dart) 在跨界三角形上插值切点和 UV，并收集共边。曲面版保持开放切口，屋顶与下方建筑能分开。部分小物按落脚点归片。切线可复现，开局随机变换摆放和朝向。

[puzzle/stage.dart](puzzle/stage.dart) 用 Flutter Scene 创建网格、拾取并离屏渲染三张参考图。纹理由 Dart 运行时绘制。音乐与音效由 [score.dart](puzzle/audio/score.dart) 合成，原生端由 flutter_soloud 播放。效果库的网页构建通过 Dart 绑定调用 Web Audio。原生应用无需网页容器或模型资源。效果库的 WebP 只是列表封面。

## 回归测试

```sh
dart analyze lib/shrineShell test
flutter test
```
