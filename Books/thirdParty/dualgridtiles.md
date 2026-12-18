# DualGridTiles 双网格地图编辑器

`ThirdParty/DualGridTiles` 用 4 × 4 PNG 图集绘制自动衔接的地形，支持逐像素修改瓦片、分层放置场景装饰，并能导出 SakuraGame 的 engine2d 可直接加载的地图资源包。浏览器版、Electron 桌面版和 MCP 服务都在本机处理工程与图片。当前版本为 1.0.0，通过 Git 子模块接入 SakuraGame。[项目说明](https://github.com/raywang3543/DualGridTiles/blob/0c14be86855f06cb439127f269f6bb68ced4868c/README.md) · [包定义](https://github.com/raywang3543/DualGridTiles/blob/0c14be86855f06cb439127f269f6bb68ced4868c/package.json)

## 项目功能与作用

- **绘制双网格地形。** 一张宽 W、高 H 的地图有 W × H 个显示格和 (W+1) × (H+1) 个数据点。每个显示格读取四角的 0 或 1，按左上、右上、左下、右下的权重 1、2、4、8 相加，得到 0–15 的瓦片编号。改动一个角点会更新相邻最多四格。0 和 1 各自代表什么由图集画面决定，例如「赤砂峡谷」用 0 表示沙地、1 表示红岩台地。[网格计算](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/src/grid.js)
- **管理地形笔刷与图集。** 每支笔刷有独立的图集和数据网格，可以新增、替换、重排、隐藏或删除。最下方的可见笔刷用 0 号瓦片铺底，上层跳过 0 号，其余瓦片按 PNG 透明度叠加。修改图集中的一个瓦片会同步改变当前笔刷中使用该编号的所有格子。[地图与瓦片编辑](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/src/editor.js)
- **布置场景装饰。** 支持导入 PNG、单个放置、批量散布和按地形自动铺设。每个对象可以移动、缩放、水平翻转、复制或删除。装饰层可以排序、隐藏或锁定。已放置的对象在地形变化后保留原位置。[图层与对象](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/src/world.js) · [内置素材与自动铺设](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/src/art.js)
- **保存工程与交付游戏资源。** 工程 JSON 内嵌图集和装饰图片，可重新打开编辑。游戏资源包将地图清单与 PNG 分开存放，供 engine2d 直接读取。也可单独导出合成地图、图集、装饰数据和网格数据。[资源包生成](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/src/game-package.js) · [engine2d 接入说明](../packages/engine2d.md#dualgrid-双网格地图)

## 启动方式

浏览器版直接打开 [index.html](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/index.html)，保留同级的 `src/` 目录即可。本地网页服务只需 Node.js 24 或更高版本。桌面版与 MCP 服务需要 **Node.js 24 或更高版本**和 pnpm 10.30.1。首次安装依赖时从 SakuraGame 仓库根目录执行以下命令。表中的命令均在 `ThirdParty/DualGridTiles` 内执行。

```bash
cd ThirdParty/DualGridTiles
pnpm install --frozen-lockfile
```

| 入口 | 命令与访问方式 |
| --- | --- |
| 本地网页 | 运行 `bash start-service.sh`、Windows 的 `start-service.bat` 或 `pnpm start`，打开 [http://127.0.0.1:7011/](http://127.0.0.1:7011/)。无需安装依赖。脚本可接收一个端口参数，端口被其他服务占用时会报错。 |
| Electron 桌面 | 运行 `pnpm run client`。也可在 macOS、Linux 上运行 `bash start-client.sh`，在 Windows 上双击 `start-client.bat`。脚本在缺少 Electron 时自动安装依赖。客户端直接加载本地页面，不占用端口。再次启动会激活已有窗口。 |
| MCP 服务 | `node mcp/server.mjs` 启动本地 stdio 服务，等待客户端发送请求。只使用 MCP 时可用 `pnpm install --frozen-lockfile --prod` 安装运行依赖。 |
| 自动化检查 | 完整安装依赖后，`pnpm test` 检查编辑器和 MCP，`pnpm run mcp:test` 单独检查 MCP。在图形桌面运行 `pnpm run client:test` 检查 Electron。 |

[网页启动脚本](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/start-service.sh) · [Windows 网页启动脚本](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/start-service.bat) · [macOS 和 Linux 桌面启动脚本](https://github.com/raywang3543/DualGridTiles/blob/0c14be86855f06cb439127f269f6bb68ced4868c/start-client.sh) · [Windows 桌面启动脚本](https://github.com/raywang3543/DualGridTiles/blob/0c14be86855f06cb439127f269f6bb68ced4868c/start-client.bat) · [桌面入口](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/electron/main.cjs)

## 使用方法

1. 启动后默认为空工程。点击 **打开** 选择 [赤砂峡谷工程](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/examples/desert.json) 体验单层地形和两层装饰，或打开 [松风群岛工程](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/examples/islands.json) 查看小径如何叠加到草地上。
2. 从头制作时，点击 **新建** 设置名称、宽高和逻辑格边长，再点 **选择 PNG 图集**，例如导入 [沙漠图集](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/examples/desert.png)。图集按编号 0–15 从左到右、从上到下排列成 4 × 4，每块为边长 8–512 像素的正方形，无边距或间距。每支笔刷单独识别贴图像素。逻辑格边长为 8–128，地图宽高各为 1–128 格，逻辑地图每边最多 4096。逻辑格留空时取首张图集的瓦片边长，超过逻辑上限时自动缩小。
3. 在 **地图编辑** 中选中地形笔刷，按 G 绘制 1，按 W 擦回 0。按 I 选取瓦片，在观察器中切换四角，查看相邻格的变化。要增加一层地形，点 **地形笔刷 → 新增**。要保留当前布局并更换图片，点 **瓦片图集 → 替换**。在 **瓦片绘制** 中可逐像素修改所选瓦片。纹理过滤可选最近邻或线性。逻辑格为 48 时，96 × 96 图集对应 0.5 倍，768 × 768 图集对应 4 倍，可以在同一地图混用。放大画布直接显示可见瓦片的纹理。
4. 切到 **场景装饰**，选中素材后单击放置，或按 S 批量散布。按 V 选取并拖动对象，用方向键微调。导入装饰时每张 PNG 对应一种素材，每边最多 512 像素。装饰 PNG 单张上限为 5 MiB。地形图集单张上限为 20 MiB，图集合计最多 33,554,432 像素。
5. 点击 **保存** 保留可编辑的工程 JSON。浏览器会下载文件，桌面端会打开系统保存对话框。需要在游戏中使用时，再选 **导出 → 游戏资源文件夹**。导出资源包后，未保存的工程仍会显示星号。

| 保存或导出项 | MCP `format` | 内容与用途 |
| --- | --- | --- |
| 保存工程 JSON | `project` | `DualGridTiles` v2，包含全部笔刷、网格、内嵌 PNG、图层及对象。可读入 v1 工程并另存为 v2。 |
| 游戏资源文件夹 | `folder` | 必须提供新目录或空目录的 `outputPath`。直接写出地图清单、图集、装饰和两张烘焙遮罩。 |
| 游戏资源包 ZIP | `package` | 根目录的 `map.json` 使用 `DualGridMap` v1，引用 `tilesets/` 中的图集和 `decorations/` 中的装饰图片。保留原分辨率、过滤方式与隐藏层，省略编辑锁和笔刷直径。自动生成 `lighting/` 下的两张遮罩。 |
| 环境光遮蔽、静态投影 PNG | `ao`、`shadow` | 分别导出 AO 或静态投影，与游戏资源包使用相同的参数。 |
| 地图 PNG | `map` | 按逻辑像素尺寸合成可见地形和装饰，排除辅助网格、选框与视图缩放。 |
| 装饰数据 JSON | `decor` | `DualGridDecorations` v1，含装饰素材、图层、显隐和对象变换，不含地形。 |
| 当前图集 PNG | `atlas` | 当前地形笔刷的 16 块瓦片，保留透明通道。 |
| 当前瓦片编号 CSV | `tiles` | 当前笔刷各格的 0–15 编号，W 列、H 行，无表头。 |
| 当前数据网格 CSV | `data` | 当前笔刷各角点的 0 或 1，W+1 列、H+1 行，无表头。 |

### 导出游戏资源文件夹

在地图编辑器中选择「导出 → 游戏资源文件夹」，新建或选择空目录。浏览器需要支持目录写入权限，例如本机服务上的 Chrome 或 Edge。也可以使用桌面版或 MCP 的 `export_map`，将 `format` 设为 `folder`，`outputPath` 设为目标目录。导出会保留已有文件，遇到非空目录会提示另选位置。

地图目录包含 `map.json`、`tilesets/`、`lighting/` 和可选的 `decorations/`。游戏从清单中的 `brushes[].atlas`、`assets[].png`、`lighting.ao`、`lighting.shadow` 读取相对路径。`assets[].png` 沿用原字段名，实际文件扩展名可以是 `.png` 或 `.webp`。发布到 Flutter 时分别登记清单和各个图片子目录。重新导出时应整体替换该地图目录，避免保留旧扩展名的文件。

导出游戏资源文件夹或 ZIP 时，工具在本地逐张比较原 PNG、优化 PNG 和无损 WebP。只采用解码后尺寸及 RGBA 完全一致且更小的候选，保留全透明像素的颜色。高位深、带自定义色彩配置或方向信息的图片保留原 PNG。每张地图独立存放。继续编辑请另存工程 JSON，内嵌的 PNG 不会被替换。单独导出图集或光照贴图时仍输出 PNG。

### 光照烘焙

在地图编辑的「光照烘焙」中设置投影方向、影长倍率、两种强度、输出尺寸和裁边。预览会分别显示两张遮罩。导出游戏资源文件夹或 ZIP 时，编辑器会用当前工程重新烘焙两张黑色透明遮罩。透明度越高，遮蔽越强。预览、保存工程和单独导出 PNG 均非打包的前置步骤。

- `lighting.ao` 指向的遮罩记录环境光遮蔽（AO）。烘焙器采样角点高度，并由景物的透明轮廓估算脚点附近的遮蔽，适合压暗地形凹处和景物根部。
- `lighting.shadow` 指向的遮罩记录沿指定方向的地形和景物投影。方向从向右的 0° 顺时针计算，90° 表示向下。改变方向不会改变 AO。
- 只有开启装饰显示时，可见的 `depth` 和 `foreground` 层才会参与景物烘焙。`ground` 层用于纸纹、水纹等贴地笔触。旧工程中未指定类型的装饰层默认贴地。平坦地图上如果只有贴地装饰，两张遮罩均为透明。
- 工程 JSON 仅保存 `lighting` 参数。导出的 `map.json` 还会在 `lighting.ao` 和 `lighting.shadow` 中记录相对路径。`width`、`height` 分别为 1 至 4096 像素，默认匹配地图逻辑尺寸。`inset` 从四边各裁去相同数量的逻辑像素，默认为 0。游戏应将遮罩对齐到裁边后的地表范围，在动态光源之前合成。运行时移动景物不会自动改变已烘焙的遮罩。
- MCP 的 `create_project` 可传入 `lighting`。用 `apply_operations` 的 `lighting` 操作更新参数，再通过 `export_map` 的 `folder` 或 `package` 格式导出。`angle` 范围为 0 至 360，`length` 为 0 至 4，`aoStrength` 和 `shadowStrength` 为 0 至 1，界面以百分比显示强度。以下操作适用于地图四周各多半个 48 单位逻辑格的芦汀泽。

```json
{"type":"lighting","width":2070,"height":2050,"inset":24,"angle":33,"length":0.83,"aoStrength":0.25,"shadowStrength":0.26}
```

### 在游戏中加载

接入 SakuraGame 时，将 [desert.zip](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/examples/desert.zip) 复制到 Flutter 应用的 `assets/maps/`，在应用的 `pubspec.yaml` 中将 `assets/maps/desert.zip` 加入 `flutter.assets`。导入 `package:kinetic_engine_2d/dual_grid.dart` 后，在游戏的 `onLoad()` 中加载地图。也可以使用 [islands.zip](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/examples/islands.zip) 测试多层地形。[资源加载器](../../Templates/project/packages/engine2d/lib/src/dual_grid/asset.dart) · [地图组件](../../Templates/project/packages/engine2d/lib/src/dual_grid/component.dart)

```dart
final asset = await DualGridAsset.load('assets/maps/desert.zip');
final map = DualGridComponent(asset: asset, priority: -100);
world.add(map);
camera.viewfinder
  ..position = map.size / 2
  ..visibleGameSize = map.size.clone();
```

游戏应保留 `asset` 引用，在所有共享该资源的组件移除后调用一次 `asset.dispose()`。运行时可用 `map.setTerrain(5, 8, 1)` 改变角点，用 `map.getTileId(5, 8)` 查询瓦片编号。修改只作用于当前组件。

### 高度和动态遮挡

在「地图编辑」中选「高度画笔」。输入 −128 至 128 的整数，用左键涂抹，右键归零。正值使脚点上移，负值使脚点下移。高度与地形笔刷分开存储。放大画布可以查看角点数值。

在「场景装饰」中为当前图层选择绘制方式。地表适合路面和落叶。动态排序适合树、墙和岩石，同一地图内的动态层共用纵向排序。前景总在角色之后绘制。按 V 选中动态层或前景中的对象，调整脚点、遮挡时不透明度及遮挡范围。脚点线应穿过树根或墙脚，矩形应避开透明留白。画布和导出的平面 PNG 展示原始地图坐标与景物顺序。实际高度投影、角色穿行和轮廓由游戏渲染。

| 工程、ZIP 清单和 MCP 字段 | 约定 |
| --- | --- |
| `elevation` | 可选的 (H+1) 行、(W+1) 列角点高度，单位为地图像素，缺省为零。`apply_operations` 的同名操作使用 `x, y, value`，可加 `x2, y2` 绘制含端点的矩形。 |
| `plane` | `addLayer`、`layer` 支持 `ground`、`depth`、`foreground`。旧工程默认 `ground`。 |
| `foot` | `place`、`updateItem` 的脚点纵坐标比例，从图顶向下，默认 1。排序用图片中心 Y 加上 `(foot - 0.5) × 原图高 × scale`。 |
| `occlusion` | 原图归一化的左、上、右、下边界，默认 `[0,0,1,1]`。水平翻转会同步镜像范围。 |
| `fade` | 遮挡可提示角色时的最低不透明度，默认 0.45。编辑器显示百分比，文件和接口使用 0 至 1。 |


## MCP 支持与调用方法

### 接入 MCP 客户端

安装依赖后，由 MCP 客户端通过 stdio 运行 `node mcp/server.mjs`，无需打开编辑器。下面是支持 `mcpServers` 的客户端配置示例。将脚本路径替换为本机绝对路径。如果客户端找不到 Node.js，可将 `command` 也换成 Node.js 可执行文件的绝对路径。

```json
{
  "mcpServers": {
    "dualgridtiles": {
      "command": "node",
      "args": ["/path/to/SakuraGame/ThirdParty/DualGridTiles/mcp/server.mjs"]
    }
  }
}
```

[客户端配置模板](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/mcp/mcp.json) · [stdio 服务入口](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/mcp/server.mjs)

### 工具及参数

下表中的「工程来源」从本地工程 JSON 文件路径 `path`、工程 JSON 文本 `project` 和内置示例 `example` 中选一项。`example` 可选 `desert` 或 `islands`。工程上限为 96 MiB。输入和输出路径建议使用服务进程可访问的绝对路径。

| 工具名 | 主要参数 | 行为 |
| --- | --- | --- |
| `get_example` | 可选 `id`。 | 省略时列出示例，指定 `desert` 或 `islands` 时返回完整工程文本和概览。 |
| `validate_project` | 必填工程来源。 | 检查工程结构、角点、图集尺寸、装饰图片及对象引用。通过后返回 `valid: true` 和工程概览。 |
| `project_info` | 必填工程来源。可选 `grid`、`layer`、`offset`、`limit`。 | 返回地图尺寸、笔刷、素材和图层。指定 `grid` 查询某支笔刷的角点和瓦片编号，指定 `layer` 分页查询装饰对象，每页默认 100 个，最多 500 个。 |
| `create_project` | 必填 `name`、`width`、`height`、`atlasPath`。可选 `size`、`filter`、`brushName`、`includeBuiltins`、`operations`、`outputPath`。 | 从本地 PNG 图集创建工程，默认加入内置装饰素材。可在创建时执行绘制操作。 |
| `list_operations` | `{}` | 列出编辑操作、字段、必填项、坐标规则和输出格式。 |
| `apply_operations` | 必填工程来源和 `operations`。可选 `outputPath`。 | 按顺序执行 1–4096 个操作，可编辑地形、笔刷、装饰素材、图层和对象。返回新工程或文件路径。 |
| `preview_map` | 必填工程来源。可选 `maxSide`。 | 返回可见地形和装饰的 PNG 预览及尺寸。最长边上限默认 1024 像素，可设为 32–2048。 |
| `export_map` | 必填工程来源和 `format`。可选 `brush`、`outputPath`。 | 按上方保存和导出表生成文件。`atlas`、`tiles` 和 `data` 使用指定的笔刷，默认索引为 0。 |
| `create_editor_link` | 必填工程来源。可选 `target`。 | 生成含完整工程的本机编辑链接。默认 `desktop`，选 `browser` 可生成本机网页链接。 |

- `size` 规定每格逻辑边长，`brushes[].tilePixels` 记录每块贴图的实际像素边长。`create_project`、`addBrush`、`replaceAtlas` 和 `brush` 支持 `filter`，取 `nearest` 或 `linear`。替换图集不会改变坐标或数据网格。
- 笔刷和装饰层各自从底到顶编号，索引从 0 开始。`point`、`line`、`rectangle`、`fill` 使用角点坐标，允许取到右边界 W 和下边界 H。`tile` 使用格子坐标，最大为 (W−1, H−1)。
- 装饰对象的 `x`、`y` 表示图片中心，以地图左上角为原点，使用未缩放的地图像素。`scale` 表示相对原图的倍数，`flip` 表示水平翻转。修改锁定层的对象前需先解锁该层。
- **每次调用独立执行。** 指定 `outputPath` 时只创建新文件，已有同名文件会报错。省略时，创建、编辑和导出工具直接返回最多 1 MiB 的文件内容。工程文本放在 `project`，CSV 与装饰 JSON 放在 `text`，PNG 和 ZIP 放在 `base64`。

[MCP 工具注册](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/mcp/index.mjs) · [工程处理与导出](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/mcp/core.mjs) · [编辑器链接解析](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/src/editor.js)

### 调用示例

客户端初始化后用 `tools/list` 查看工具定义。下例在「赤砂峡谷」中绘制一块红岩台地，再向「沙漠景物」层放置仙人掌。将两个示例中的 `/path/to/` 换成本机目录，确保输出文件尚不存在。

```json
{
  "jsonrpc": "2.0",
  "id": 2,
  "method": "tools/call",
  "params": {
    "name": "apply_operations",
    "arguments": {
      "example": "desert",
      "operations": [
        {"type": "rectangle", "brush": 0, "x": 5, "y": 3, "x2": 9, "y2": 6, "value": 1},
        {"type": "place", "layer": 1, "assetId": "saguaro", "x": 140, "y": 90}
      ],
      "outputPath": "/path/to/canyon.json"
    }
  }
}
```

将返回的 `path` 传给 `validate_project` 校验，再传给 `preview_map` 查看合成结果。要继续手动调整，用相同的 `path` 调用 `create_editor_link`，复制返回的完整链接，在桌面端选择 **文件 → 打开剪贴板中的地图链接**。链接包含地图和图片，持有链接的人可以读取整个工程。较大的工程可直接用 **打开** 载入 JSON。

下例将编辑后的工程导出为 engine2d 地图目录。若已在编辑器中手动调整，请先保存工程，再将 `path` 改为最新工程的路径。

```json
{
  "jsonrpc": "2.0",
  "id": 3,
  "method": "tools/call",
  "params": {
    "name": "export_map",
    "arguments": {
      "path": "/path/to/canyon.json",
      "format": "folder",
      "outputPath": "/path/to/canyon"
    }
  }
}
```
