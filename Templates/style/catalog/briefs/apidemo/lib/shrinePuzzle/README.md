# 春日神社 · 立体拼图

用 Chrome 打开同目录的 `play.html` 即可离线体验，无需安装软件包。浏览器须支持 WebGL 2 和 Web Audio。点击「开始拼图」，十片会随机散开。任意相邻的两片都能作为起点。

- 左键或单指拖动碎片。移近另一片的正确接缝时，金色星光会提示位置。松手或停留约 0.24 秒即可拼合。松在别处可以自由摆放。
- 右键或 Shift 加左键拖动单片或整组，左右转向、上下调整俯仰。也可以选中后按 Q / E 转动。触屏点「旋转」后拖动，点「移动」切回。
- 可以抓住组合内的任意一片继续移动和拼合。拖动空白处平移，滚轮缩放，点准星将所有组放回视野。查看「原貌」不会改变摆放。
- 「示范拼合」优先演示选中组的一次连接。撤回可逐步拆组，右上角圆箭头会重新打散。音符开关控制声音。

十片从十个独立组拼成一个整体，共九次连接。每次合并只计一次，撤回时音乐跟随进度回退。

| 已完成连接 | 新加入的声音 |
| --- | --- |
| 0 | 风声、稀疏琴音 |
| 2 | 低音和木质拨弦 |
| 4 | 延音和声 |
| 7 | 笛声旋律 |
| 9 | 高音声部与一次性收尾乐句 |

## 运行与重建

Flutter Web 演示库的源入口为 `main.dart`。从 `Templates/style/catalog/briefs/apidemo` 执行 `flutter run -d web-server -t lib/shrinePuzzle/main.dart`。实际渲染与声音运行在独立网页内。

`shrine.glb` 是 Blender 导出的十节点模型，使用 EXT_meshopt_compression。网页内已嵌入同一份模型、解码器及 Three.js。模型使用用户提供的 wise-prompt-eval/src/hakurei 中的神社、庭院、道具与植物生成逻辑，保留静态场景，无角色。许可见 LICENSE.txt。配乐和拼合声由 source/music.js 实时合成。

如需重建，在空的工作目录中执行以下步骤。D 指向本文件所在目录，H 指向原项目的 src/hakurei，均使用绝对路径。只修改网页时可跳过模型步骤。

```sh
npm install three@0.184.0 meshoptimizer@1.1.1 esbuild@0.28.2
export NODE_PATH="$PWD/node_modules"

# 可选，重新生成模型。使用 Blender 5.2.1，先将 blender 加入 PATH。
npm install @napi-rs/canvas@1.2.1 gltfpack@1.3.0
./node_modules/.bin/esbuild "$D/source/extract.ts" --alias:hakurei="$H" --bundle --platform=node --external:@napi-rs/canvas --outfile=extract.cjs
node extract.cjs
blender -b --factory-startup --python-exit-code 1 -P "$D/source/cut.py" -- garden.glb
./node_modules/.bin/gltfpack -i garden.glb -o "$D/shrine.glb" -vpf -vp 16 -vt 16 -kn -km -cc -ce ext

# 重新打包独立网页
node "$D/source/build.cjs"
```
