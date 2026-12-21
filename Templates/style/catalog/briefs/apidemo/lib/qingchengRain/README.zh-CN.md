# 雨后青城山

[English](README.md)

在 `Templates/style/catalog/briefs/apidemo/` 下运行独立入口。

```sh
flutter pub get
flutter run -d macos --enable-flutter-gpu -t lib/qingchengRain/main.dart
```

## 山行

- 长按画面半秒沿路前进，松开停步。拖动画面环顾。点击「自动游览」或按空格跟随山路，再次点击、按空格或点击场景可停止。
- W、S 前进和后退，A、D 在步道内横移，按住 Shift 加速。方向键转头和俯仰。
- 点击「切换天气」选择雨后、晴天、山雾或细雨，T 依次切换。过渡持续 4.5 秒，中途切换会从当前天气继续变化。
- 首次点击或按键后启动声音。天气菜单左上角可切换声音，也可以按 M。H 隐藏或恢复界面，R 回到起点并恢复雨后天气。

## 实现

演示依据用户提供的《雨后青城山》源码，用 Dart 和 Flutter Scene 重建。原有的浏览器模块、平台授权、网页设置与 Three.js 运行库不随演示加载。

- `trail.dart` 把原项目的 26 米路段组织成 15 段循环的游览路线，涵盖石阶、竹林、栈道、幽潭、汀步、峡谷、溶洞、过溪桥和跌水等。按段号生成不同的树石分布。步道内允许横移，沿路游览速度为 1.56 米每秒。
- `geometry.dart`、`valley.dart` 和 `forest.dart` 在后台生成地形、倒角石块、木栏、枝干、竹节、叶簇和水面。`mountain.dart` 只保留当前路段及前后各两段。
- `textures.dart` 用周期噪声生成岩石纹理，用 Dart Canvas 绘制三类枝叶。五份 `.fmat` 由应用的构建钩子编译。溪面共享一张随视线前方水位移动的平面反射图，高差处的倒影为近似效果。
- `sound.dart` 以 Dart 生成 PCM，用 flutter_soloud 混合溪流、雨滴、林鸟、脚步与原项目的 D 调五声音阶乐句。溪声声像跟随岸边方位，细雨声跟随天气。

在同一目录用 `flutter test test/qingcheng_rain_test.dart` 检查路段衔接、步道净高、行走、天气和网格。
