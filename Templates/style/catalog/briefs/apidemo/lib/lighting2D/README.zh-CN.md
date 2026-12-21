# 萤火遗庭 · 2D 光照

[English](README.md)

演示库中搜索 `lighting2D` 或「萤火遗庭」。在 `apidemo/` 中可单独运行以下入口。

```sh
flutter run -d macos -t lib/lighting2D/main.dart
flutter run -d chrome -t lib/lighting2D/main.dart
```

- 点按或拖动会接管光蝶，点「巡游」可恢复自动飞行。光蝶保持在石柱外，避免发光中心被实体完全遮住。
- 夜间将光蝶停在日晷左上侧，反复点「法线光照」对比石缝明暗和铜环高光。开关默认开启，保持光源位置、投影和相机不变。
- 开启法线光照后点「灯高」，按 120、300、45 世界单位循环切换，比较入射角对金属反光的影响。白天主灯随环境暗色淡出。
- 「扇形」切换圆形光和旋转光束。「投影」仅控制主灯的射线遮挡。把光蝶停在石柱附近，切换开关比较投影。
- 「夜色」在白天和夜间渐变。「轮廓」显示绿色光源边界、红色阻光轮廓和黄色可见范围。

[场景代码](court.dart) 使用本仓库 [engine2d 的光照模块](../../../../../../project/packages/engine2d/lib/lighting.dart)。画面以 1672 × 941 的 [原始底图](assets/court.webp) 建立世界坐标。六个石柱的多边形是静态遮挡物。两盏石灯、四处冷光和光蝶的主灯、加法光与脉冲光由引擎合成。[前景组件](fireflies.dart) 绘制蝶翼、光迹、萤火和石柱边缘反光。

底图使用内置 imagegen 生成。演示预览来自 Chrome 中的运行画面。原生构建会使用 engine2d 已声明的 Flame 扩展，其中 spine_flutter 在 macOS 上需要 CocoaPods。

[法线贴图](assets/court_normal.webp) 与底图同尺寸。RG 编码表面法线的 X、Y 分量，B 标出铜饰、石板和水面的镜面强度。离线工具根据底图的色相、亮度和日晷范围估算材质并计算多尺度高度梯度。安装 libwebp 的 `dwebp` 和 `cwebp` 后，在 `apidemo/` 运行 `dart tool/bake_court_normals.dart` 即可重新烘焙。运行时只给光蝶主灯额外绘制一次，灯笼、冷光和光晕跳过法线计算。
