# Material2D 材质工具

[Material2D](../../ThirdParty/Material2D/README.md) 随主仓库提供。使用 Node.js 24 和 npm，在仓库根目录执行以下命令即可启动桌面端。

```sh
cd ThirdParty/Material2D
npm ci
npm run client
```

也可直接运行工具目录下的 `start-client.sh` 或 `start-client.bat`。桌面端从本地构建产物加载，网页预览可另运行 `npm start`，默认使用 5176 端口。使用 `npm run client:pack` 为本机打包。独立应用只包含编辑器，MCP 服务从工具源码目录运行。

## 从 MCP 预览到游戏资源

1. 将 [MCP 模板](../../ThirdParty/Material2D/mcp/mcp.json) 中的服务条目合并到宿主配置，替换 `args` 里的脚本绝对路径。宿主通过标准输入输出启动 Node.js 进程，无需启动网页或应用。
2. 调用 `list_material_options` 查询参数。用 `image_info` 确认原图尺寸，再用 `preview_material` 调节光照。可先试用内置示例，参数见[调用示例](../../ThirdParty/Material2D/README.md#mcp-接入)。
3. 如需手动调整，向 `create_editor_link` 传入相同参数并指定 `"baseUrl": "material2d://app/"`，复制链接，在桌面端选择「文件 → 打开剪贴板中的材质链接」。大于 1 MiB 的图片先在桌面端打开，再使用省略图片来源的参数链接。含图链接携带完整原图，请按素材权限保管。
4. 确认效果后，直接在桌面端导出合并贴图，或调用 `export_maps` 并指定 `"maps": ["engine2d"]` 和新的 `outputDir`。MCP 每次调用独立执行。桌面端手调后需要把导出的 `_material.json` 内容作为 `params` 传回 MCP，才能复用调整值。
5. 在 engine2d 中让原图和 `_engine2d.png` 使用相同的世界矩形。将贴图解码为 `ui.Image`，用 `NormalSurface(image: map, bounds: worldRect, encoding: NormalEncoding.rgSpecular)` 添加到光照层。RG 为法线 XY，B 为镜面反射强度。预览中的光源位置、灯高和颜色不写入贴图。
