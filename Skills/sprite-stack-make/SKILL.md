---
name: sprite-stack-make
description: 将对齐的俯视 PNG 和灰度高度图转换为 Flame 可加载的精灵堆叠资源，支持批量导出、法线、投影和 360° 离线旋转预览。适用于制作 Sprite Stacking 切片、重新烘焙现有素材或接入 kinetic_engine_2d。
---

# 制作精灵堆叠资源

## 输入约定

- 先看原图和高度图，核对视角、方向、尺寸和 Alpha。每个坐标代表一根竖直像素柱，原图提供整根柱子的基础色和透明度。透明处为空。建议使用俯视图和清晰的透明边界。
- 高度图为等尺寸静态灰度 PNG，黑色对应第 0 层，白色对应最高层。黑色仍保留底层像素。支持 8 位灰度、16 位灰度和三通道等值的 RGB 图。只用原图的 Alpha。
- 可选的底部高度图指定柱子的起始层，适合车底、桥洞或屋檐。有效区域的底部不得高于顶部。一个坐标只能记录一段连续高度。需要多段时分件制作，共用原画布和旋转中心。
- 只有彩色图时，先取得或制作配准的高度图，并说明推断部分。不要把亮度直接当作物体高度。

## 导出

转换和预览只需 Python 环境，无需 Flutter。仓库内从根目录运行，使用 Python 3.12 和 [依赖清单](requirements.txt)。以下命令用 uv 隔离依赖，也可用已安装依赖的 Python 直接运行。将输入和输出替换为本次路径。游戏中间文件放在 `Tools/Agent/`，正式交付按用户指定位置或[游戏资源约定](../implement-game/references/assets.md#资源目录约定)处理。

```sh
S=Skills/sprite-stack-make
uv run --no-project --with-requirements "$S/requirements.txt" python "$S/scripts/sprite_stack.py" \
  --source source.png --heightmap heightmap.png --normal --shadow --preview \
  --output Tools/Agent/sprite-stack/output
```

最小参数是 `--source`、`--heightmap` 和 `--output`。有底部高度图时加 `--bottom bottom.png`。批量时用 `--batch <输入根目录>` 替换单张输入图选项。每个子目录放 `source.png`、`heightmap.png` 和可选的 `bottom.png`。输出按子目录名分组。输入、输出分目录保存。重建已确认可替换的导出目录时用 `--force`，它也会移除本次关闭的可选产物。

| 参数 | 用法 |
| --- | --- |
| `--layers`、`--columns` | 默认 32 层，列数默认为层数平方根向上取整。层数和列数范围为 1 到 256。 |
| `--layer-spacing`、`--pivot X Y` | 相邻层的高度差默认 1。旋转中心以原图左上角为原点，默认画布中心。 |
| `--trim`、`--padding` | 按原图 Alpha 统一裁剪并修正旋转中心。每帧四边默认留 1 像素透明边。 |
| `--shading`、`--ao`、`--outline` | 分别烘焙侧面明暗、相邻高柱的接触暗部、向内的暗色轮廓。需要纯动态光照时可关闭静态着色。 |
| `--normal`、`--shadow`、`--preview` | 输出同布局的 RGB 法线图集、地面轮廓阴影和循环 WebP。 |
| `--config` | 传入 JSON 文件，例如 `{"layers":24,"columns":4,"preview":true}`。字段与长选项同名，层距为 `layerSpacing`，中心为 `pivot: [x, y]`。命令行覆盖配置，用 `--no-preview` 等关闭开关。 |

## 验证与交付

1. 检查 `stack.json`、`stack.png` 和清单引用的可选 PNG。切片从左到右、从上到下排列，首帧最低。图集宽高分别等于列数、行数乘以带双侧留边的帧宽、帧高。单边上限 8192，总像素上限 33554432。
2. 查看旋转预览的正面、侧面和背面。核对旋转中心、底部间隙、层间断裂和颜色。WebP 是固定俯角的离线预览，未运行实时法线着色器。
3. 需要接入或验收 Flame 时参考 [engine2d 接入说明](../../Books/packages/engine2d.md#精灵堆叠) 和 [apidemo 像素车示例](../../Templates/style/catalog/briefs/apidemo/lib/spriteStack/main.dart)。验收用户素材时，使用实际导出目录并同步 Flutter 资源声明，检查旋转、俯仰、缩放、法线开关、拆层和控制台。保留已有示例资源。
4. 运行时只需交付清单和它引用的图片。导出器还保留输入副本，便于复做。按需附上预览、配置和运行命令。报告实际验证范围和高度图无法表达的结构。

修改脚本后，用同一 Python 环境运行 `python -B -m unittest discover -s Tools/tests -p 'test_sprite_stack.py'`。
