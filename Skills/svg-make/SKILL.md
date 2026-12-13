---
name: svg-make
description: 规划插画风格与构图，创建、编辑、修复或优化可编辑 SVG 插画和图标，或把位图、Logo、线稿忠实转换为 SVG。适用于只需美术方向或 scene.json 的规划、参考图创作、图片矢量化、SVG 渲染核验和视觉修正。
---

# SVG 插画制作

## 按交付目标选择流程

| 用户目标 | 从哪里开始 | 停止条件 |
| --- | --- | --- |
| 探索风格、规划构图或拆分部件 | 见下方「规划」 | 只要选项就给出选项。需要方案时交付方向或已校验的计划，不继续出图 |
| 从文字创作，或借鉴参考图 | 查看参考图，复用已确认的计划，缺少计划时先规划 | 完成绘制和复核 |
| 把原图转成 SVG、描摹或矢量化 | 先读[原图转换](references/conversion.md)，打开原图，以原图确定方向 | 复核时与原图对照，说明保真限制 |
| 修改、修复或精简已有 SVG | 先读源码，尽可能校验并渲染基线，定位受影响的 ID | 只修改目标部分，复核未改部分 |

区分参考图是风格灵感还是需要还原的目标。若这会改变交付结果且无法从上下文判断，再询问用户。输入已经是 SVG 时直接处理源码。保留原文件和已确认版本，候选 SVG、场景与预览另存。用户只要求检查时报告发现即可。

## 规划

明确主体、用途、展示尺寸、比例、背景、必留文字与品牌特征。需要探索风格或评估可行性时读[美术方向](references/art-direction.md)，分别考虑情绪、表现手法和材质。沿用既有图标体系和目标渲染器，说明影响结果的假设。内置工具支持渐变和透明度，不支持模糊等滤镜，重要效果需要近似时先说明取舍。

新构图或需要交接时按[场景规范](references/scene-model.md)编写简短的 `scene.json`。新场景用 v2 的 `phase: "plan"`，记录意图、画布、`art_direction.description`、稳定的部件 ID 和角色。用文字描述遮挡与连接关系，暂不填写 `tag`、`parent` 或路径坐标。用下方命令校验计划。简单转换和局部修改可省略场景文件，已有 v1 映射可直接沿用。

## 绘制与编辑

按[绘制规范](references/svg-authoring.md)创建独立 SVG，使用 SVG 命名空间和宽高为正的有限 `viewBox`。按绘制顺序组织语义分组，优先用基础图元和简洁的贝塞尔路径。保留负空间、孔洞和有意的不对称。使用显式表现属性、本地资源引用和有意义的 `title`，按需添加 `desc`。禁止用嵌入或外链位图、逐像素矩形冒充矢量图。

有 v2 场景时，绘制后根据实际 SVG 为每项补齐标签和直接父级，按绘制顺序排列，更新为 `phase: "bound"`。修改时同步维护场景、ID 与引用，不把已绑定场景退回计划。

## 校验与视觉复核

将 `SKILL_DIR` 设为本文件所在目录的绝对路径，在作品目录执行下列命令。按任务选择命令，依赖和支持范围见[工具说明](references/tooling.md)。

```bash
PYTHON=python3
if [ -x "$SKILL_DIR/.venv/bin/python" ]; then
  PYTHON="$SKILL_DIR/.venv/bin/python"
elif [ -x "$SKILL_DIR/../svg/.venv/bin/python" ]; then
  PYTHON="$SKILL_DIR/../svg/.venv/bin/python"
fi

# 仅检查场景结构
"$PYTHON" "$SKILL_DIR/scripts/validate_scene.py" scene.json
# 只有已绑定的场景才加 --scene scene.json
"$PYTHON" "$SKILL_DIR/scripts/validate_svg.py" art.svg
"$PYTHON" "$SKILL_DIR/scripts/render_svg.py" art.svg --output preview.png --width 1024
```

先修复校验错误。用户文件超出支持范围时保留原特性，说明限制，能安全处理时用合适的现有渲染器。打开预览，按照[视觉复核](references/visual-review.md)检查整体和实际显示尺寸，小图标另按目标宽度渲染，透明图检查深浅背景。先处理缺失部件、轮廓、比例和遮挡，再修细节。对照原图或最佳版本，记录问题所在 ID 和可见差异，每次针对性修改后重新校验、渲染并查看。达到目标或连续三轮无改善时保留最佳版本，说明遗留问题。

- 精简或优化时读[进阶修整](references/advanced-refinement.md)。测量复杂度后再清理，XML 规范化不会简化几何。清理后重新渲染，同尺寸、同后端的像素比较只辅助判断回归。
- 只有具体的轮廓或材质问题需要额外图像参考时才读[图像辅助](references/image-guidance.md)。从选定图片局部重建时按[候选稿约定](references/vector-handoff.md)保留基线。默认直接编辑，不自动生成新图、上传素材或安装工具。

交付最终 SVG 和可用的预览，多部件作品附场景文件。简述检查结果、近似处理和未验证项。未实际打开渲染图时明确说明，不能声称已完成视觉复核。
