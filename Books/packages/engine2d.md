# engine2d Flame 二维宿主插件

engine2d 将 Flame 游戏挂载到 Flutter Widget 树，并提供按名称切换 `World` 的场景路由。Dart 包名为 `kinetic_engine_2d`，宿主建立在 Flame 1.38.2 上。游戏代码负责场景规则、输入绑定和资源接入。[包内说明](../../Templates/project/packages/engine2d/README.md) · [依赖声明](../../Templates/project/packages/engine2d/pubspec.yaml)

## 详细功能

- **挂载 Flutter 视图。** `EngineHost` 在 Widget 的状态初始化时调用 `createGame`，再把同一实例交给 `GameWidget`。默认加载视图为深色背景，初始化失败时显示异常信息。需要重建游戏实例时，以新 Widget key 重建宿主状态。
- **按名称替换场景。** 应用可以提供从场景 ID 到 `World` 工厂的映射，`EngineGame.onLoad()` 安装 Flame 的 `RouterComponent`。有场景映射时必须提供可用的初始 ID。路由使用 `maintainState: false`。切换前触发 `onSceneChanging()`，应用可以借此清理即将退出的场景资源或引用。空映射时可在 `EngineGame` 子类中直接组织 Flame 场景。
- **联动焦点和前后台。** 指针按下或抬起时宿主请求游戏焦点。应用处于 `resumed` 且游戏拥有主焦点时，`onHostActiveChanged(true)` 通知游戏。应用可以覆盖回调以挂起输入或提交中立网络输入，默认回调为空。宿主卸载时移除焦点与生命周期监听，游戏的 `onDispose()` 调用 `dispose()` 和 Flame 父类钩子。[GameInput 的 Flame 接入设计](../game-input/development-plan.md#2dengine-和-flame) · [GameAsset 的 Flame 接入设计](../game-asset/development-plan.md#2dengine-和-flame) · [GameNet 的 Flame 接入设计](../game-net/development-plan.md#2dengine-和-flame)
- **图集默认使用双线性采样。** `EngineGame` 在绘制图集子区域和批量图集时，将绘制参数中的 `FilterQuality.none` 替换为 `atlasFilterQuality`，默认值为 `FilterQuality.low`。`Paint` 上的 `low`、`medium` 或 `high` 优先生效。需要沿用 Flame 的最近邻默认值时，从 `dart:ui` 导入 `FilterQuality`，并传入 `atlasFilterQuality: FilterQuality.none`。[图集采样源码](../../Templates/project/packages/engine2d/lib/src/atlas_sampling_canvas.dart)

## 公开 API

导入 `package:kinetic_engine_2d/engine_2d.dart`。

| 类型 | 签名或成员 | 用途 |
| --- | --- | --- |
| `EngineHost` | `const EngineHost({Key? key, required EngineGame Function() createGame})`、`createGame` | Flutter 宿主 Widget。接收游戏实例工厂并管理输入焦点。 |
| `EngineGame` | `EngineGame({Map<String, World Function()> scenes = const {}, String? initialScene, Color background = const Color(0xFF101418), FilterQuality atlasFilterQuality = FilterQuality.low})` | 配置命名场景、启动场景、默认背景和图集采样。非法初始场景抛出 `ArgumentError`。 |
| `EngineGame` | `background`、`backgroundColor()` | 读取背景设置，供 Flame 绘制视图背景。 |
| `EngineGame` | `Future<void> onLoad()`、`void onDispose()` | Flame 的加载和清理钩子。子类覆写时调用父类实现以保留路由初始化及清理流程。 |
| `EngineGame` | `void switchScene(String id)` | 替换当前命名场景。未知 ID 抛出 `ArgumentError`，路由尚未加载时抛出 `StateError`。 |
| `EngineGame` | `void onSceneChanging()` | 受保护的子类钩子，在路由替换之前同步执行。 |
| `EngineGame` | `void onHostActiveChanged(bool active)` | 在宿主同步前台和焦点状态时通知游戏，可用于清空玩法输入。 |

公开入口还转导出 Flame 的下列类型。[公开入口源码](../../Templates/project/packages/engine2d/lib/engine_2d.dart)

| 用途 | API |
| --- | --- |
| 世界、组件和相机 | `World`、`Component`、`PositionComponent`、`CameraComponent`、`Vector2`。 |
| 精灵及逐帧动画 | `Sprite`、`SpriteAnimation`、`SpriteAnimationTicker`、`SpriteComponent`、`SpriteAnimationComponent`。 |
| 场景与键盘事件 | `RouterComponent`、`WorldRoute`、`KeyboardEvents`。 |
| 碰撞、命中框和射线检测 | `HasCollisionDetection` 及 Flame `collisions.dart` 的完整公开导出，例如 `CollisionCallbacks`、`CircleHitbox`、`RectangleHitbox`、`PolygonHitbox`、`HasQuadTreeCollisionDetection`、`RaycastResult`。 |

## 接入示例

```dart
import 'package:kinetic_engine_2d/engine_2d.dart';

EngineHost create2dHost() => EngineHost(
  createGame: () => EngineGame(
    scenes: {'menu': () => World(), 'level': () => World()},
    initialScene: 'menu',
  ),
);
```

场景工厂应返回新 `World`。在加载完成后的菜单事件或游戏逻辑中调用 `game.switchScene('level')`。[游戏源码](../../Templates/project/packages/engine2d/lib/src/engine_game.dart) · [宿主源码](../../Templates/project/packages/engine2d/lib/src/engine_host.dart)

## 2D 光照

[模块入口](../../Templates/project/packages/engine2d/lib/lighting.dart) · [萤火遗庭演示](../../Templates/style/catalog/briefs/apidemo/lib/lighting2D/court.dart) · [渲染回归测试](../../Templates/project/packages/engine2d/test/engine_lighting_test.dart)

光照模块改编自 Bonfire 4.2.2，使用 Flutter Canvas 和 Flame 1.38.2。复制插件时保留 [MIT 许可和原作者声明](../../Templates/project/packages/engine2d/LICENSE)。无需安装 Bonfire。

### 在 World 中使用

```dart
import 'dart:ui';
import 'package:kinetic_engine_2d/engine_2d.dart';
import 'package:kinetic_engine_2d/lighting.dart';

class Courtyard extends World {
  final lights = LightingComponent(color: LightingPreset.night.ambient);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    // 在光照层之前绘制地面和精灵。
    lights.addOccluder(
      LightingOccluder.rect(const Rect.fromLTWH(48, -36, 16, 72)),
    );
    lights.addLight(LightSource(
      position: Vector2.zero(),
      config: LightingConfig(
        radius: 220,
        color: const Color(0x46ffb040),
        castShadows: true,
      ),
    ));
    await add(lights);
  }
}
```

每个场景使用自己的光照层，直接挂到 `World`。默认优先级为 1000000，受光对象应先绘制。优先级更高的发光细节和 `camera.viewport` 中的 HUD 不受环境暗色影响。灯和遮挡轮廓均使用世界坐标，移动、旋转、缩放相机时无需手动转换。切场景时随旧世界卸载。

| 用途 | 接口与注意事项 |
| --- | --- |
| 光源 | `addLight` 返回可移动的 `LightSource`。修改 `position`、`angle` 或 `enabled` 即可。用 `removeLight` 移除。每盏灯独立持有 `LightingConfig`，避免重复推进闪烁和脉冲时间。 |
| 形状和衰减 | `LightingType.circle`、`arc`、`rect`、`polygon`。角度单位为弧度，`arc` 的 `endRadAngle` 是扫过的角度。默认使用 `LightFalloff.smooth`，另有线性渐变和模糊。 |
| 混合 | `cutout` 按强度擦除环境暗色，再叠加色调。用透明色保留底图原色。环境透明时可用 `additive` 直接给底图增亮，再统一应用环境色。 |
| 昼夜 | `lights.applyPreset(LightingPreset.dusk)` 从当前颜色平滑过渡。支持 day、dusk、night、dungeon，也可用 `animateToColor` 指定目标色。 |
| 随身灯和移动遮挡 | 在 `PositionComponent` 混入 `WithLighting` 后调用 `lighting.setup(config)`，用 `lighting.animateTo` 渐变参数。混入 `WithLightingOcclusion` 后实现 `lightingOccluders`，返回随物体更新的世界轮廓。覆写挂载、更新和卸载方法时调用父类实现。支持嵌套组件和 `HasVisibility`。 |
| 地图 | `addOccluder` 接收矩形或多边形的静态快照。改变轮廓时先 `removeOccluder` 再登记。可以用 `mergeOccluderTileGrid` 合并阻光瓦片。Tiled 的对象读取和坐标换算由调用方负责。 |
| 检查 | `lights.debug = true` 绘制绿色光源边界、红色遮挡轮廓和黄色可见多边形。`shadowComputations` 记录最近一次绘制实际重算的多边形数。 |

### 法线贴图、镜面高光与灯高

用 [Material2D](../thirdParty/material2d.md) 预览受光效果，导出「engine2d 合并贴图」，得到下例使用的 `rgSpecular` 纹理。预览灯光不会写入贴图。

按 [GameAsset 目录约定](GameAsset.md#2d-材质与地图资源)登记图片。沿用上面 `Courtyard` 的导入并增加 `import 'package:game_asset/game_asset.dart';`。在场景中持有 `final images = GameImageCache();`。下面两段代码在 `onLoad()` 中依次执行，最后调用 `await add(lights);`。若场景已绘制底图，沿用其世界矩形即可。

```dart
final base = await images.load(AssetRef(AssetCategory.sprite, 'materials/courtyard.png'));
final map = await images.load(AssetRef(AssetCategory.sprite, 'materials/courtyard_engine2d.png'));
final bounds = Rect.fromLTWH(0, 0, base.width.toDouble(), base.height.toDouble());
await add(SpriteComponent(sprite: Sprite(base), size: Vector2(bounds.width, bounds.height)));
```

将 [NormalSurface](../../Templates/project/packages/engine2d/lib/src/lighting/normal_surface.dart) 直接添加到光照层。下面的 `map` 是已解码的 `dart:ui.Image`，`bounds` 与底图绘制的世界矩形对齐。贴图由调用方管理，移除材质后再释放。程序由 Flutter 按包内 [Shader 声明](../../Templates/project/packages/engine2d/pubspec.yaml) 打包，可在加载图片时并行调用 `NormalSurface.loadProgram()`，把结果传入 `program` 预热。

```dart
lights.add(NormalSurface(
  image: map,
  bounds: bounds,
  encoding: NormalEncoding.rgSpecular,
  normalStrength: .8,
  specularStrength: 2.1,
  shininess: 22,
));
final lamp = lights.addLight(LightSource(
  position: Vector2(645, 396),
  config: LightingConfig(
    radius: 580,
    height: 120,
    color: const Color(0x50ffac44),
    castShadows: true,
  ),
));
lamp.config = lamp.config.copyWith(height: 300);
```

单独检查法线和高光的作用时，可暂设 `lights.normalLightingEnabled = false`，保留灯光和投影，检查后恢复为 `true`。待底图和材质组件全部移除后调用 `images.dispose()`，由缓存统一释放两张图片。

- 默认 `NormalEncoding.rgb` 用 RGB 存储 XYZ，值从 [0, 1] 映射至 [-1, 1]。X 向右、Y 向下、Z 朝向屏幕外，使用 Y 向上的贴图时设置 `flipY: true`。`rgSpecular` 将 X、Y 存在 RG，重建正 Z，蓝色通道控制镜面强度。两种格式都用透明度控制覆盖范围，推荐无损纹理。
- [片元着色器](../../Templates/project/packages/engine2d/shaders/normal_light.frag) 计算相对平面的 Lambert 明暗变化，叠加正交视角下的 Blinn–Phong 镜面高光。`normalStrength` 调整法线倾斜程度，`specularStrength: 0` 关闭高光，`shininess` 越大高光越集中。平坦的哑光材质保留基础光效。
- `LightingConfig.height` 是光源距受光面的垂直距离，与半径同单位，默认为 100，必须大于零。可用 `lighting.animateTo` 过渡。高度改变光线入射角和高光分布，光斑半径和二维遮挡轮廓保持不变。
- 材质作用于光照层下方对应的世界区域，包括在该区域内先绘制的精灵。可按区块添加多个互不重叠的材质，或用透明像素排除局部区域。光源沿用形状与投影裁剪。`cutout` 的法线效果随环境暗色淡出，`additive` 在环境色之前绘制。推荐平滑或线性衰减，使用模糊边缘时法线效果只覆盖原始形状。
- 不添加材质时无需加载 Shader 和贴图。可用 `surface.enabled` 停用材质，或对装饰灯设置 `normalLighting: false`。每个可见的受光组合复用既有形状、阴影与材质 Shader，采样一次贴图，无需额外的全屏离屏层。`lights.normalPasses` 记录上次绘制的材质次数。「萤火遗庭」夜间只给主灯启用，开关前后分别为 1 和 0。

### 投影与性能

只有 `castShadows: true` 的光源计算硬阴影。灯在遮挡物内部时会被完全挡住。光斑边缘的渐变不改变阴影硬度。按需要设置 `lights.quality`，低、中、高分别使用 24、64、160 条基础射线，另对唯一角点方向及其两侧补射。

- 混入组件在挂载和移除时更新所属世界的注册表。渲染前按光照半径和模糊范围剔除屏外光源。
- [静态遮挡索引](../../Templates/project/packages/engine2d/lib/src/lighting/shadow_cache.dart) 按 256 世界单位划分网格。超大墙体和查询范围有回退路径。相机移动、灯光转向和改变颜色可以复用静态可见多边形。光心、投影半径、质量或静态几何变化时重新计算。移动遮挡物只让覆盖它的灯跳过缓存。
- [射线计算](../../Templates/project/packages/engine2d/lib/src/lighting/lighting_occluder.dart) 按 64 个角度区间筛选候选边。复杂地图优先合并相邻墙体，装饰光保持默认关闭投影。
- [基准入口](../../Templates/project/packages/engine2d/benchmark/shadows.dart) 可在带 Web 宿主的工作区作为 Flutter Web release 入口执行。每档预热 5 组、采样 15 组、每组 30 次，输出每盏灯求可见多边形的中位耗时。该数据不含场景更新、图层合成或 GPU 绘制。

## 精灵堆叠

[模块入口](../../Templates/project/packages/engine2d/lib/sprite_stack.dart) · [转换技能](../../Skills/sprite-stack-make/SKILL.md) · [Web 示例](../../Templates/style/catalog/briefs/apidemo/lib/spriteStack/main.dart) · [回归测试](../../Templates/project/packages/engine2d/test/sprite_stack_test.dart)

把 `stack.json`、`stack.png` 和清单引用的可选 `normal.png`、`shadow.png` 放入同一目录，在应用的 `pubspec.yaml` 声明这些资源。像素画建议使用最近邻采样。下面的加载方式适合由游戏持有、多个场景实例共享的资源。

```dart
import 'dart:ui' show FilterQuality;
import 'package:kinetic_engine_2d/engine_2d.dart';
import 'package:kinetic_engine_2d/sprite_stack.dart';

class RallyGame extends EngineGame {
  RallyGame() : super(atlasFilterQuality: FilterQuality.none);
  SpriteStackAsset? _rover;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final rover = await SpriteStackAsset.load('assets/rover/stack.json');
    _rover = rover;
    world.add(SpriteStackComponent(
      asset: rover, position: Vector2.zero(), scale: Vector2.all(3),
      yaw: .6, pitch: .55, light: const SpriteStackLight(),
    ));
  }

  @override
  void onDispose() {
    super.onDispose();
    _rover?.dispose();
  }
}
```

- **视角与锚点**。组件的 `position` 对应地面的旋转中心。用 `yaw` 水平转动，正值顺时针，用 `pitch` 改变俯角，单位为弧度。俯角限制在 0.1 到 π/2，π/2 为正俯视。Flame 的 `angle` 旋转投影后的整张图。检查切片时可在构造时设置 `groupSize: 6`，运行时增大 `groupGap` 分离各组，归零复原。
- **光照和投影**。传入 `SpriteStackLight` 并加载法线后，独立的平行光着色器按每个切片的 RGB 法线计算漫反射。方位角 `azimuth` 从地面 +X 向 +Y 增大，仰角为 `elevation`，强度由 `ambient` 和 `power` 控制。光源不自动跟随场景的 `LightingComponent`。阴影为贴在脚底的黑色轮廓，强度由 `shadowOpacity` 控制。只需基础贴图时，加载时可传 `loadNormals: false, loadShadow: false`。
- **深度和性能**。默认每次更新按 `(position.y * 16).round() + depthBias` 设置同一父节点中的绘制优先级。设置 `sortByY: false` 后可自行设置 `priority`。排序粒度为整个物体，交叉穿插的部件应拆开。无动态光照时原生平台使用批量图集绘制，Web 使用逐帧区域采样来保留清晰的像素边缘。低俯角自动补绘，每层最多绘制 12 次。层距很大时可增加切片数并缩小层距。
- **资源生命周期**。`SpriteStackAsset.load` 默认使用 `rootBundle`，可注入 `AssetBundle` 或预加载的 `normalProgram`。共享资产由调用方释放，各组件只释放自己的着色器实例。

进入 `Templates/style/catalog/briefs/apidemo/`，执行 `flutter pub get` 和 `flutter run -d web-server -t lib/spriteStack/main.dart`，在浏览器打开终端输出的地址。像素车的[原图、高度图和配置](../../Templates/style/catalog/briefs/apidemo/lib/spriteStack/input/)保留在源码旁。可从仓库根目录重新生成资源。

```sh
S=Skills/sprite-stack-make
D=Templates/style/catalog/briefs/apidemo/lib/spriteStack
uv run --no-project --with-requirements "$S/requirements.txt" python "$S/scripts/sprite_stack.py" \
  --source "$D/input/source.png" --heightmap "$D/input/heightmap.png" \
  --bottom "$D/input/bottom.png" --config "$D/input/config.json" \
  --output Tools/Agent/sprite-stack/rover
```

确认预览后，只将 `stack.json`、`stack.png`、`normal.png` 和 `shadow.png` 同步到 `lib/spriteStack/assets/`。

### stack.json v1

`texture`、可选的 `normal` 和 `shadow` 都是同目录 PNG 文件名。`order` 为 `bottom-to-top`。第 z 个切片从 0 开始，行号为 `z ~/ columns`，列号为 `z % columns`。每格包括 `frameWidth × frameHeight` 个像素和四边各 `padding` 个透明像素。省略 `padding` 时为 0。`rows` 等于 `layers / columns` 向上取整，尾部空格不绘制。`pivot` 是裁剪后帧内的像素坐标，可落在帧外。`layerSpacing` 是未缩放的相邻切片高度差。法线图与彩色图集同尺寸，阴影图与单帧同尺寸且无留边。见[示例清单](../../Templates/style/catalog/briefs/apidemo/lib/spriteStack/assets/stack.json)。

## DualGrid 双网格地图

[模块入口](../../Templates/project/packages/engine2d/lib/dual_grid.dart) · [地图编辑器](https://github.com/raywang3543/DualGridTiles/blob/0c14be86855f06cb439127f269f6bb68ced4868c/README.md) · [沙漠资源包](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/examples/desert.zip) · [双地形群岛资源包](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/examples/islands.zip)

导出含烘焙光照的地图包后，`asset.lighting` 提供环境光遮蔽 `ao`、静态投影 `shadow` 和裁边后的逻辑矩形 `bounds`。两张图均以透明度表示遮蔽强度。渲染时将 `bounds` 按地表的平移和缩放换算到世界坐标，分别采样两张图，再叠加动态光源。`DualGridComponent` 不会自动合成遮罩。无烘焙数据的地图和可编辑工程返回 `null`。两张图随 `asset.dispose()` 一起释放。

在 [DualGridTiles](../thirdParty/dualgridtiles.md) 中选择「导出 → 游戏资源文件夹」。SakuraGame 工程按 [GameAsset 目录约定](GameAsset.md#2d-材质与地图资源)登记清单和贴图子目录。导入 `package:game_asset/game_asset.dart` 与 `package:kinetic_engine_2d/dual_grid.dart`，在游戏的 `onLoad()` 中加载地图。

```dart
final ref = AssetRef(AssetCategory.atlas, 'maps/forest/map.json');
final asset = await DualGridAsset.load(ref.bundleKey);
final map = DualGridComponent(asset: asset, priority: -100);
await world.add(map);
```

由场景保存 `asset` 引用，最后一个使用它的组件卸载后调用一次 `asset.dispose()`。地图上的碰撞、通行和触发规则由游戏定义。

下面的独立 Flutter 应用示例将 `assets/maps/desert.zip` 直接登记在应用的 `pubspec.yaml`。已通过 GameAsset 打包的地图无需重复登记。

```yaml
flutter:
  assets:
    - assets/maps/desert.zip
```

下面的最小应用让相机居中并显示整张地图。

```dart
import 'package:flutter/widgets.dart';
import 'package:kinetic_engine_2d/engine_2d.dart';
import 'package:kinetic_engine_2d/dual_grid.dart';

void main() => runApp(const Directionality(
  textDirection: TextDirection.ltr,
  child: EngineHost(createGame: DesertGame.new),
));

class DesertGame extends EngineGame {
  DualGridAsset? _asset;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final asset = await DualGridAsset.load('assets/maps/desert.zip');
    _asset = asset;
    final map = DualGridComponent(asset: asset, priority: -100);
    world.add(map);
    camera.viewfinder
      ..position = map.size / 2
      ..visibleGameSize = map.size.clone();
  }

  @override
  void onDispose() {
    super.onDispose();
    _asset?.dispose();
  }
}
```

### 加载方式和生命周期

- **ZIP**。直接传入 ZIP 的资源键。通过 `archive` 在内存中读取根目录的 `map.json` 及 PNG、WebP 图片，无需写入文件系统。
- **地图文件夹**。游戏可以直接传入 `assets/maps/desert/map.json`。将清单和子目录 `assets/maps/desert/tilesets/`、`assets/maps/desert/lighting/`、`assets/maps/desert/decorations/` 分别加入 Flutter 的资源声明。没有装饰素材时省略后者。引擎每批并行读取至多六张图片，并按清单顺序绘制。路径以清单所在目录为基准。地形、装饰和两张光照遮罩都可以使用 PNG 或静态 WebP。按清单中的完整文件名读取，包括名为 `assets[].png` 的装饰路径。读取时先校验文件格式与图像尺寸，再交给 Flutter 解码。
- **工程 JSON**。直接传入编辑器「保存」生成的 `DualGridTiles` v2 工程，图集和装饰从内嵌 PNG 读取。旧版 v1 工程需先用编辑器打开后另存。仅含装饰的 JSON 无法独立生成地图。
- **资源所有权**。`DualGridAsset.load` 默认使用 `rootBundle`，可传入 `bundle` 指定 `AssetBundle`。多个组件可以共享同一份资源。组件卸载时释放本地绘制缓存，最后一个使用者移除后由调用方释放资源。

### 地形与装饰

`asset.width`、`asset.height` 以瓦片为单位，`asset.tileSize` 是逻辑格边长。`asset.brushes[i].tilePixels` 是该笔刷每块贴图的像素边长。两者可以不同，逻辑格 48 可同时使用每块 24 像素和 192 像素的图集。`filter` 取 `nearest` 或 `linear`，分别对应 `FilterQuality.none` 与 `FilterQuality.low`。组件默认以左上角为原点，地图右侧和下侧的边界数据点可编辑。笔刷和装饰层各自从底到顶编号，索引从 0 开始。以下代码使用沙漠示例中的图层名称。

```dart
map.setTerrain(5, 8, 1, brush: 0);
final corner = map.getTerrain(5, 8);
final tileId = map.getTileId(5, 8);
map.setLayerVisible('沙漠景物', false);
map.setLayerVisibleAt(0, true);
map.showDecorations = true;
```

- **网格**。`getTerrain` 和 `setTerrain` 访问 0 或 1 的角点，范围是 `0..width`、`0..height`。`getTileId` 访问格子，坐标严格小于宽高。角点按左上、右上、左下、右下的权重 1、2、4、8 合成 0–15 的编号。修改角点会影响相邻最多四格。运行时修改只作用于当前组件。
- **合成**。`setBrushVisible(index, visible)` 控制地形。最下方可见地形绘制 0 号瓦片，上层跳过 0 号并保留其他瓦片的透明度。装饰绘制在全部地形上方，按图片中心定位，保留缩放和水平翻转，裁切到地图边界。按名称设置显隐会影响所有同名装饰层，按索引可单独控制。总开关为 `showDecorations`。
- **性能**。按层缓存绘制指令。原生端可对最近邻笔刷批量绘制。Web 和线性过滤的笔刷使用单格源矩形取样，避免相邻贴图串色。`groundFilter` 控制贴地装饰的过滤方式，平滑过滤保留小数锚点及尺寸。连续改点时在下一次绘制前合并同一笔刷的更新。游戏可以通过角点、瓦片编号和 `asset.layers` 中的对象位置定义碰撞、寻路等玩法规则。

### 角色与景物共同排序

默认 `map.render` 会画完整地图。需要角色走到树木前后时，在地图本地坐标系中分两次画。可把 `renderGround` 的结果缓存到地表图。每帧根据可见范围调用 `map.depth.render`，最后画军旗、状态条和指令。避免在场景树中再次绘制同一地图。缓存时记录 `map.groundRevision`。修改角点、笔刷或贴地装饰显隐后，版本变化时更新地表缓存。

```dart
void drawScene(ui.Canvas canvas, DualGridComponent map, ui.Rect view,
    ui.Offset feet, void Function(ui.Canvas) drawSoldier,
    void Function(ui.Canvas) drawOutline) {
  map.renderGround(canvas);
  map.depth.render(canvas, view, [
    DualGridActor(
      foot: feet,
      bounds: const ui.Rect.fromLTWH(-12, -36, 24, 38),
      draw: drawSoldier,
      reveal: drawOutline,
    ),
  ]);
}
```

- 示例里的 `ui` 指 `dart:ui`。地图像素坐标下，`foot` 是未投影的落脚位置，`bounds` 相对脚点，`view` 是投影后的可见矩形。绘制回调的原点已经移动到脚点并减去双线性采样的 `asset.elevationAt(foot)`。地表变形与输入反算由游戏按自己的相机投影处理。高度不改变碰撞或视野。
- 地表先画，动态层与角色按脚点 Y 从小到大绘制，同高度的景物先于角色，角色保持提交顺序。前景最后画。`depth.query(view)` 按空间分区、可见性和投影边界筛选景物。`paintProp` 回调可以按需要调整景物绘法，调用 `prop.paint(canvas, opacity: opacity)` 保留翻转和透明度。
- 只提交玩家可见的角色。为友方设置 `reveal`，引擎根据遮挡区域与角色边界的交叠程度淡化景物，并用景物原图的透明通道裁切提示。没有 `reveal` 的角色正常参与排序，不触发提示。字段取值见[地图编辑说明](../thirdParty/dualgridtiles.md#高度和动态遮挡)。

## 目录结构图

```text
Templates/project/packages/engine2d/
├── LICENSE
├── README.md
├── analysis_options.yaml
├── benchmark/
├── shaders/
│   ├── normal_light.frag
│   └── sprite_stack.frag
├── test/
├── lib/
│   ├── dual_grid.dart
│   ├── engine_2d.dart
│   ├── lighting.dart
│   ├── sprite_stack.dart
│   └── src/
│       ├── dual_grid/
│       ├── lighting/
│       ├── sprite_stack/
│       ├── atlas_sampling_canvas.dart
│       ├── engine_game.dart
│       └── engine_host.dart
└── pubspec.yaml
```
