# Material2D · 2D 材质工坊

从一张普通图片生成高度图、切线空间法线贴图和镜面反射强度图，也可以导出 engine2d 的合并纹理。网页、Electron 桌面客户端、MCP 服务和 Node.js 命令行使用同一套 [生成算法](src/maps.js)。目录可独立复制，运行时无需 Flutter 或 SakuraGame 的其他工程。

## 启动

使用 Node.js 24 或更高版本和 npm。从 SakuraGame 仓库根目录启动网页服务。

```sh
cd ThirdParty/Material2D
./start-service.sh
```

Windows 使用 `start-service.bat`。也可运行 `npm start`。脚本按需安装依赖和构建网页，默认地址为 [http://127.0.0.1:7010/](http://127.0.0.1:7010/)。重复启动会显示已有服务地址，其他服务占用端口时会报错。可指定端口，例如 `./start-service.sh 17010` 或 `start-service.bat 17010`。按 Ctrl+C 停止。使用 `npm run build` 可生成 `dist/`，通过 HTTP 静态服务加载。网页在浏览器本地解码、计算并导出，图片不会发送到服务器。

## Electron 桌面客户端

在工具目录运行 `npm run client`。也可以使用 macOS / Linux 的 `./start-client.sh` 或 Windows 的 `start-client.bat`，脚本会在缺少依赖时运行 `npm ci`。首次安装依赖和下载 Electron 需要联网。

- 普通启动会在缺少构建产物或源码更新时自动构建。桌面窗口直接从 `material2d://app/` 加载本地资源，无需打开网页服务。
- 使用「文件」菜单打开图片、导出全部贴图，或打开从 MCP 复制的材质链接。打开图片用 ⌘/Ctrl+O，导出全部用 ⌘/Ctrl+Shift+S。
- 开发时先运行 `npm run dev`，再在另一个终端运行 `npm run client:dev`，连接 7009 端口的 Vite 服务。
- `npm run client:pack` 在 `release/` 中生成当前平台与架构的应用，重建时替换同一目标目录。应用可独立运行，只含桌面编辑器。macOS 使用本机临时签名，未做 Apple 公证。

## MCP 接入

与 MidiConverter 一样，Material2D 提供本机 stdio 服务。完成 `npm ci` 后，将 [mcp/mcp.json](mcp/mcp.json) 的 `material2d` 条目合并到客户端的 `mcpServers` 中，把脚本路径换成本机绝对路径。若桌面宿主找不到 Node.js，将 `command` 也换成 Node.js 24 可执行文件的绝对路径。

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

客户端会自动启动服务，网页和 Electron 均可关闭。手动调试可用 `npm run mcp`，它会等待标准输入。配置宿主时直接用 `node` 启动脚本，避免 npm 日志混入协议输出。

| 工具 | 用途 |
| --- | --- |
| `list_material_options` | 查看材质预设、通道约定、材质和光照参数范围及默认值 |
| `image_info` | 读取格式、字节数、透明通道和校正旋转后的尺寸 |
| `preview_material` | 返回 PNG 预览，`view` 默认为 `lit`，也可选下方四种贴图之一。长边上限 `maxEdge` 默认 640，可设为 32–1024 |
| `generate_maps` | 以 base64 返回原尺寸 PNG 和参数 JSON，编码前总计最多 4 MiB |
| `export_maps` | 向指定的 `outputDir` 写入原尺寸 PNG 和参数 JSON，返回绝对路径。检测到同名文件会拒绝导出 |
| `create_editor_link` | 创建包含材质和光照参数的网页或桌面链接，供继续调整 |

图片输入使用本地 `path`、纯 `base64` 或 `"example": "court"` 三选一。建议使用绝对路径。MCP 接受 32 MiB 以内的 PNG、JPEG、WebP 和 AVIF。服务按宿主进程权限访问本机文件，只有 `export_maps` 会写入文件。预览、内嵌图片和生成结果会返回给调用方。

例如，向 `preview_material` 传入以下参数即可预览「萤火遗庭」石材。光源位置以左上角为原点，x、y 范围为 0 到 1。光源高度 27 表示图片长边的 27%。

```json
{
  "example": "court",
  "preset": "stone",
  "params": { "strength": 5.5 },
  "light": { "x": 0.34, "y": 0.58, "height": 27, "color": "#ffda9c" }
}
```

要继续编辑，向 `create_editor_link` 传入相同参数。默认链接指向 `http://127.0.0.1:7010/`，需先启动网页服务。使用其他端口时，将 `baseUrl` 设为实际地址。桌面端增加 `"baseUrl": "material2d://app/"`，复制返回的完整 URL，在「文件 → 打开剪贴板中的材质链接」中载入。省略图片来源会沿用当前图片，指定 `court` 会切回内置示例。通过路径或 base64 提供的图片最多 1 MiB，原始图片会嵌入链接，分享前请确认内容适合公开。

要导出，向 `export_maps` 传入以下参数，替换输入和输出路径。省略 `maps` 将生成 `height`、`normal`、`specular`、`engine2d` 四张贴图。光照只影响预览，无需传给导出工具。

```json
{
  "path": "/absolute/path/stone.png",
  "outputDir": "/absolute/path/stone-maps",
  "preset": "stone",
  "params": { "strength": 5.5 },
  "maps": ["engine2d"]
}
```

## 调整材质

1. 启动时会打开「萤火遗庭」的原图。点「打开图片」、拖入图片或粘贴剪贴板图片。建议使用 PNG、JPEG 或 WebP，支持透明背景。每边最多 8192 像素，总像素不超过 16,777,216。动画按静态图片处理。
2. 选择通用、粗糙石材、抛光金属、细纹织物预设。滑块旁的数值可以直接编辑。切换底部缩略图检查各张贴图，点「对比」后拖动分界线，左边显示原图。亮处应当凹陷时打开「反转高度」。
3. 在光照预览中拖动光源，或点「自动环绕」。点准星隐藏光源标记。用滚轮缩放，点缩放百分比查看 100% 视图，按住空格或鼠标中键拖动平移。光照设置里的灯高和半径按图片长边的百分比计算。
4. 在「导出贴图」中选择单张 PNG，或下载含四张 PNG 和材质参数 JSON 的 ZIP。把 JSON 拖回窗口或点预设右侧的文件按钮恢复参数。换图时保留材质参数，重置按钮回到选中的预设。光源位置及光照设置只影响预览。

| 参数 | 效果 |
| --- | --- |
| 高度对比、平滑半径 | 拉开或压缩灰度层次，按原图像素抑制笔触和噪点 |
| 凹凸强度、细节保留 | 调整法线倾角，以及细节与大范围起伏的混合比例 |
| 翻转绿通道 | 将标准法线图从 Y 向下改为 Y 向上。合并贴图始终保持 engine2d 默认方向 |
| 亮度阈值、反射强度 | 限制反光区域、调节其亮度，与高度反转独立 |
| 平铺边界 | 从图片另一边取样。适合原本可平铺的素材，无法修复原图自身的接缝 |

### 文件格式

所有贴图均为原尺寸 8 位 RGBA PNG，保留源图透明度。法线等数据纹理应按线性数值读取，避免做颜色校正或有损压缩。

| 文件后缀 | 通道含义 |
| --- | --- |
| `_height.png` | 黑低白高，RGB 三通道相同 |
| `_normal.png` | RGB 对应 XYZ，映射范围为 [-1, 1]。默认 X 向右、Y 向下、Z 朝向观察者 |
| `_specular.png` | 黑色无镜面反光，白色反光最强。灰度值为强度遮罩 |
| `_engine2d.png` | RG 存储法线 XY，B 存储镜面强度，运行时重建正 Z |
| `_material.json` | 可由网页和命令行复用的材质参数 |

在 engine2d 中将合并图解码为 `ui.Image`，用 `lights.add(NormalSurface(image: map, bounds: worldRect, encoding: NormalEncoding.rgSpecular))` 加到光照层。矩形要与底图对齐。生成时已应用凹凸强度，初次接入建议保持 `normalStrength: 1` 和 `flipY: false`。光源、阴影和环境色仍由场景单独配置。

## 命令行

在工具目录运行。默认生成到原图旁的 `<图片名>-maps/`，同名输出会被覆盖。使用 `--out` 指定其他目录。

```sh
npm run bake -- public/court.webp --preset stone --out ./out
node cli.js public/court.webp --config ./out/court_material.json --out ./out-copy
node cli.js --help
```

`--preset` 可选 `general`、`stone`、`metal`、`fabric`。`--config` 接受完整参数或部分覆盖值，优先于预设。例如生成较浅的浮雕，同时保留小范围亮点。

```json
{ "strength": 2.5, "smooth": 1, "threshold": 65, "gain": 1.4 }
```

## 处理流程和限制

- 先从亮度估算高度，按透明度加权做两种尺度的可分离滑动平均，再用左右和上下高度差计算单位法线。镜面遮罩来自亮度的平滑阈值。算法不依赖某个场景的坐标、固定色域或图片尺寸。
- 单张图片无法唯一确定真实高度或材质。画进原图的阴影、白色印花都可能误导算法。优先使用光照均匀的底色图，必要时在外部修整灰度图。「萤火遗庭」原演示对铜饰和石缝另有专用规则，通用预设会产生不同的结果。
- 网页通过 Web Worker 计算材质，光源移动只更新光照。WebGL 2 使用 Lambert 漫反射与 Blinn–Phong 镜面高光，禁用 WebGL 时使用 Canvas 2D。预览不模拟具体游戏的环境遮罩、遮挡物及投影。
- 大图预览最多约 210 万像素，长边最多 1800 像素，Canvas 2D 回退模式长边最多 780 像素。缩小时底栏标明预览尺寸。导出时重新按完整分辨率生成，细节可能与小预览有差异。浏览器与 Sharp 对不同色彩空间、半透明像素的解码也可能略有差异。

## 验证

`npm test` 覆盖高度和法线方向、透明边缘、反光、平铺、参数校验、CLI、EXIF 旋转、参数回读和 MCP 子进程调用。单测 MCP 可运行 `npm run mcp:test`。在有桌面环境的机器上运行 `npm run client:test`，验证真实 Electron 窗口中的链接、光照、预览和 PNG 导出。`npm run build` 检查浏览器端与 Worker 的生产构建。

示例 [court.webp](public/court.webp) 取自本仓库 apidemo「萤火遗庭」的生成底图，随工具提供以便离线试用。
