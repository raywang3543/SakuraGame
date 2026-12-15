# Flutter Scene Editor 场景编辑

新建 3D 场景时，先用 [Vegetation Studio](foliage-mass-prototype.md) 生成适用的模型和光照，再按需用 Flutter Scene Editor 完成场景组装和调整。独立模型仍按 [GLB 资产规则](../../Skills/plan-game/references/art-references.md#3d-游戏)交付。

## 检测环境

策划时检查已连接的 Flutter Scene Editor MCP、系统应用目录或用户指定的安装位置。macOS 可用以下命令检查常见位置及版本。

```sh
for app in "/Applications/Flutter Scene Editor.app" "$HOME/Applications/Flutter Scene Editor.app"; do
  if test -x "$app/Contents/MacOS/Flutter Scene Editor"; then
    printf '%s\n' "$app"
    plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist"
  fi
done
```

实现时复查当前环境。通过 MCP 的 `tools/list` 或桌面界面确认能导入模型、编辑和保存场景。没有连接 MCP 时仍可使用桌面界面。未检测到编辑器、当前版本不可用或场景无需加工时，沿用 [GLB 接入流程](../../Skills/implement-game/references/assets.md#3d-场景)，无需安装编辑器。

## 编辑与导出

1. **准备输入。** 在 Vegetation Studio 中用 `scene_export_glb` 设置 `includeLighting: true`，将同次导出的模型和光照 JSON 放到 `Tools/Agent/` 下的制作目录，记录实际路径。保留关键机位参考，方便对照。
2. **搭建场景。** 在 Flutter Scene Editor 中导入 GLB，核对单位、轴向、枢轴和材质。按 `art-plan.md` 调整节点层级、布局、地标、遮挡与机位。对照 JSON 中的主光、补光、环境光、曝光和阴影校准画面。先核实编辑器支持的导入格式，无法直接读取 Vegetation Studio 的 JSON 时可按参数设置预览灯光。
3. **确定游戏采用的光照。** 若调整后的灯光和环境随场景保存，加载时应用场景设置，避免再叠加原始 JSON。若保留原始光照，在交付场景中移除对应的预览灯光，随包提供同次导出的 JSON，运行时用 [VegetationSceneLighting](../packages/engine3d.md#vegetationstudio-光照导入) 应用。该接口会替换环境光并清除天空盒，须复核最终效果。
4. **保存并复查。** 保存最终场景（如 `level.fscene`），连同它引用的模型、预制体、贴图、材质和环境文件一起交接。用相对路径组织依赖，重新打开场景核对修改。按[资源目录约定](../../Skills/implement-game/references/assets.md#资源目录约定)同步到 `project/arts/` 和 GameAsset。只用于制作的文件留在 `Tools/Agent/`。

## 场景编译与加载

以[模板引擎](../../Templates/project/packages/engine3d/pubspec.yaml)对应的 [flutter_scene 0.24.3 资源构建流程](https://pub.dev/packages/flutter_scene/versions/0.24.3) 为例，`.fscene` 是构建输入，`.fsceneb` 是生成的运行时文件。按当前工程锁定版本核对以下步骤。

1. 在承载场景的 `project/packages/GameAsset/` 中检查构建钩子。使用原生场景时按需补齐兼容的 `flutter_scene`、`hooks` 依赖，在 `hook/build.dart` 中调用 `buildScenes`，按需调用 `buildMaterials`。在该包的 `pubspec.yaml` 下将 `flutter_scene_generated/` 登记到 `flutter.assets`，另行登记直接读取的光照 JSON 等文件。同一目录下的 GLB 和场景文档采用不同主文件名，避免生成同名文件。
2. 在 `SceneHost.prepareScene` 中按包内源路径加载。以下示例使用编辑器保存的环境设置。若由游戏应用原始光照，省略 `applyStageTo` 并按上文加载 JSON。

   ```dart
   final level = await loadScene(
     'assets/3d/models/scenes/forest/level.fscene',
     package: 'game_asset',
     applyStageTo: scene,
   );
   if (scene.isDisposed) return;
   scene.add(level);
   ```

3. 从 Web release 正式入口确认游戏加载了最终场景。选取一个在编辑器中调整过的地标，同机位核对位置、朝向、材质和阴影。检查依赖请求、碰撞边界和镜头遮挡，确保脱离编辑器和制作目录仍能独立构建与运行。
