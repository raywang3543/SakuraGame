# Material2D 2D 材质贴图工具

`ThirdParty/Material2D` 从一张普通图片生成高度图、法线贴图和镜面反射贴图，也能直接导出 SakuraGame 的 engine2d 光照层使用的合并贴图。网页编辑器、Electron 桌面版、CLI 和 MCP 服务共用同一套生成算法。当前版本为 1.0.0，通过 Git 子模块接入 SakuraGame。[项目说明](https://github.com/raywang3543/Material2D/blob/03604dc268d6642b3512f87033f54e889e5c0398/README.md) · [包定义](https://github.com/raywang3543/Material2D/blob/03604dc268d6642b3512f87033f54e889e5c0398/package.json)

## 项目功能与作用

- **生成材质贴图。** 工具根据原图亮度估算高度，用相邻像素的高度差计算法线，再按亮度阈值生成镜面反射强度遮罩。支持调整平滑半径、凹凸强度、细节保留和反射强度。原图中画好的阴影和高光也会影响计算，建议优先使用光照均匀的底图。[生成算法与预设](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/src/maps.js)
- **实时检查光照。** 拖动光源或让它自动环绕，观察凹凸方向和高光范围。编辑器通过 Web Worker 生成贴图，移动光源时只更新光照。预览优先使用 WebGL 2，也支持 Canvas 2D。大图预览会缩小，导出时按原尺寸重新生成。[贴图计算与导出](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/src/worker.js) · [光照计算](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/src/light.js)
- **复用材质参数。** 可单独保存一张 PNG，也可将四张贴图和参数 JSON 一起导出为 ZIP。将 JSON 拖回编辑器或交给 CLI，可以把同一套设置用于其他图片。光源位置、灯高和颜色只影响预览。[编辑器操作](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/src/main.js) · [CLI 实现](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/cli.js)

## 启动方式

从源码运行需要 **Node.js 24 或更高版本**和 pnpm 10.30.1。首次使用时从 SakuraGame 仓库根目录执行以下命令。下表中的命令均在 `ThirdParty/Material2D` 内执行。

```bash
cd ThirdParty/Material2D
pnpm install --frozen-lockfile
```

| 入口 | 命令与访问方式 |
| --- | --- |
| 本地网页 | 运行 `bash start-service.sh`、Windows 的 `start-service.bat` 或 `pnpm start`，按需安装依赖并构建，默认地址为 [http://127.0.0.1:7010/](http://127.0.0.1:7010/)。脚本可接收一个端口参数，端口被其他服务占用时会报错。 |
| Electron 桌面 | `pnpm run client`。也可在 macOS、Linux 上运行 `bash start-client.sh`，在 Windows 上运行 `start-client.bat`。启动时按需构建页面，从本地加载，无需启动网页服务。 |
| 桌面开发与打包 | 开发时先运行 `pnpm run dev`，固定监听 `127.0.0.1:7009`，再在另一个终端运行 `pnpm run client:dev`。用 `pnpm run client:pack` 在 `release/` 下生成当前平台的独立编辑器。CLI 和 MCP 仍从源码目录运行。 |
| CLI 与 MCP | `node cli.js --help` 查看命令行参数。`node mcp/server.mjs` 启动 stdio 服务，等待客户端通过标准输入发送请求。 |

[网页启动脚本](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/start-service.sh) · [Windows 网页启动脚本](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/start-service.bat) · [macOS 和 Linux 桌面启动脚本](https://github.com/raywang3543/Material2D/blob/03604dc268d6642b3512f87033f54e889e5c0398/start-client.sh) · [Windows 桌面启动脚本](https://github.com/raywang3543/Material2D/blob/03604dc268d6642b3512f87033f54e889e5c0398/start-client.bat) · [桌面入口](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/electron/main.cjs) · [打包脚本](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/electron/package.mjs)

## 使用方法

1. 打开编辑器，使用内置的「萤火遗庭」[示例底图](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/public/court.webp)，或点击 **打开图片**、拖入或粘贴自己的图片。图片每边最多 8192 像素，总像素不超过 16,777,216。
2. 在 **材质参数** 中选择通用材质、粗糙石材、抛光金属或细纹织物。切换底部缩略图检查高度和法线。若亮处应当凹陷，开启 **反转高度**。为可平铺素材生成贴图时，可开启 **平铺边界**，让边缘从图片另一侧取样。
3. 切回 **光照预览**，拖动光源或点击 **自动环绕**。在 **光照设置** 中调整灯高、半径和高光锐度，用 **对比** 检查原图与受光效果。若反光区域太大，回到材质参数提高亮度阈值。
4. 点击 **导出贴图 → engine2d 合并贴图** 下载单张 PNG。需要保留参数时，选择 **全部贴图与参数** 下载 ZIP。所有 PNG 均为原尺寸 8 位 RGBA，保留源图透明度。

| 文件后缀 | 内容与用途 |
| --- | --- |
| `_height.png` | 灰度高度图，黑低白高。 |
| `_normal.png` | RGB 分别存储法线 XYZ。默认 X 向右、Y 向下、Z 朝向观察者。开启 **翻转绿通道** 可改为 Y 向上。 |
| `_specular.png` | 灰度镜面反射遮罩，越亮表示反射越强。 |
| `_engine2d.png` | RG 存储法线 XY，B 存储镜面反射强度，着色器重建正 Z。始终使用 Y 向下的约定。 |
| `_material.json` | 生成贴图所用的材质参数，可通过 **载入材质参数 JSON** 恢复。 |

接入 SakuraGame 时，将原图和 `_engine2d.png` 登记为 Flutter 资源。原图用于绘制场景，将合并贴图解码为 `ui.Image` 后，把 `NormalSurface` 直接添加到 `LightingComponent`。下例的 `map` 是合并贴图，`worldRect` 是原图在世界坐标中的绘制区域。光源和环境色由游戏场景单独设置。[NormalSurface 接口](../../Templates/project/packages/engine2d/lib/src/lighting/normal_surface.dart) · [「萤火遗庭」光照层用例](../../Templates/style/catalog/briefs/apidemo/lib/lighting2D/court.dart)

```dart
lights.add(
  NormalSurface(
    image: map,
    bounds: worldRect,
    encoding: NormalEncoding.rgSpecular,
  ),
);
```

使用 CLI 时，下面的命令先用石材预设生成四张贴图及参数 JSON，再读取同一份参数重新生成。省略 `--out` 时，结果保存在原图旁的 `<图片名>-maps/` 中。**CLI 会覆盖同名输出文件。**

```bash
cd ThirdParty/Material2D
node cli.js public/court.webp --preset stone --out ./out
node cli.js public/court.webp --config ./out/court_material.json --out ./out-copy
```

## MCP 支持与调用方法

### 接入 MCP 客户端

安装依赖后，客户端可通过 stdio 直接运行 `node mcp/server.mjs`。生成、预览和导出均由本机 Node.js 进程完成，无需启动网页或桌面端。以下是支持 `mcpServers` 的客户端配置示例，将脚本路径替换为实际绝对路径。若客户端找不到 Node.js，也可将 `command` 换成 Node.js 可执行文件的绝对路径。

```json
{
  "mcpServers": {
    "material2d": {
      "command": "node",
      "args": ["/path/to/SakuraGame/ThirdParty/Material2D/mcp/server.mjs"]
    }
  }
}
```

[客户端配置模板](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/mcp/mcp.json) · [stdio 服务入口](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/mcp/server.mjs)

### 工具及参数

图片来源从本地文件路径 `path`、纯 Base64 数据 `base64` 和内置示例 `"example": "court"` 中选一项。MCP 支持不超过 32 MiB 的 PNG、JPEG、WebP 和 AVIF。输入和输出路径建议使用服务进程可访问的绝对路径。

| 工具名 | 主要参数 | 行为 |
| --- | --- | --- |
| `list_material_options` | `{}` | 返回材质预设、贴图类型、通道约定、材质与光照参数的范围和默认值。 |
| `image_info` | 必填图片来源。 | 返回格式、字节数、透明通道和校正图片方向后的尺寸。 |
| `preview_material` | 必填图片来源。可选 `preset`、`params`、`light`、`view` 和 `maxEdge`。 | 返回 PNG 预览和参数。默认显示光照效果 `lit`，也可指定单张贴图类型。长边上限默认为 640 像素，可设为 32–1024。 |
| `generate_maps` | 必填图片来源。可选 `preset`、`params` 和 `maps`。 | 以 Base64 返回原尺寸 PNG 和参数 JSON，编码前合计最多 4 MiB。更大的结果可用 `export_maps`。 |
| `export_maps` | 同 `generate_maps`，另需指定 `outputDir`。 | 将所选 PNG 和参数 JSON 写入本机目录，返回绝对路径。发现同名输出文件时拒绝覆盖。 |
| `create_editor_link` | 可选图片来源、`preset`、`params`、`light` 和 `baseUrl`。 | 返回可继续编辑的本机网页或桌面链接。省略图片来源时沿用当前图片，指定 `court` 时切回内置示例。 |

- `preset` 可选 `general`、`stone`、`metal`、`fabric`，默认为 `general`。`params` 只需传入要覆盖的参数。
- `maps` 是贴图类型数组，省略时生成 `height`、`normal`、`specular`、`engine2d` 四张贴图。无论选择哪几张，都会附带参数 JSON。
- `light.x` 和 `light.y` 以左上角为原点，取值为 0–1。`light.height` 和 `light.radius` 按图片长边的百分比计算。

[MCP 工具注册](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/mcp/index.js) · [图片处理与导出](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/mcp/core.js) · [材质链接解析](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/src/share.js)

### 调用示例

客户端初始化后用 `tools/list` 查看工具定义。下例用粗糙石材预设预览「萤火遗庭」，将凹凸强度调为 5.5，灯高设为图片长边的 27%。

```json
{
  "jsonrpc": "2.0",
  "id": 2,
  "method": "tools/call",
  "params": {
    "name": "preview_material",
    "arguments": {
      "example": "court",
      "preset": "stone",
      "params": {"strength": 5.5},
      "light": {"x": 0.34, "y": 0.58, "height": 27, "color": "#ffda9c"}
    }
  }
}
```

要继续编辑，将工具名改为 `create_editor_link` 并保留相同参数。默认链接指向 `http://127.0.0.1:7010/`。若启动时指定了其他端口，请将 `baseUrl` 设为实际地址。使用桌面端时，在 `arguments` 中增加 `"baseUrl": "material2d://app/"`，复制返回的完整链接，选择 **文件 → 打开剪贴板中的材质链接**。通过 `path` 或 `base64` 传入的原图会嵌入链接，持有链接的人可以读取图片。图片超过 1 MiB 时，先在编辑器打开原图，再生成只含参数的链接。

要将同一材质用于游戏，调用 `export_maps` 并将下例的输出目录替换为本机路径。每次调用独立执行。若已在编辑器中手动调整，需将导出的 `_material.json` 内容作为 `params` 传入。光照设置只影响预览，导出时省略 `light`。

```json
{
  "jsonrpc": "2.0",
  "id": 3,
  "method": "tools/call",
  "params": {
    "name": "export_maps",
    "arguments": {
      "example": "court",
      "preset": "stone",
      "params": {"strength": 5.5},
      "maps": ["engine2d"],
      "outputDir": "/path/to/court-maps"
    }
  }
}
```
