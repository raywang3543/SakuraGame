---
name: brief-search
description: 当用户询问当前有哪些演示效果、有没有某种演示效果，或要求查看某个或全部演示效果时使用。查询 SakuraGame 的 API Demo 演示库，按意图返回中文名称和描述，或可直接打开的演示链接。
---

# 查询与查看演示效果

读取仓库中的 [briefs.json](../../Templates/style/catalog/briefs/briefs.json) 和 [catalog.dart](../../Templates/style/catalog/briefs/apidemo/lib/catalog.dart)。按效果键关联清单中的 `description` 与 `scenes` 中的中文名称。沿用清单顺序，按名称、效果键和描述语义匹配，也可结合上下文确定「刚才那个」所指的演示。

## 按用户意图回答

| 用户意图 | 回复 |
| --- | --- |
| 「当前有哪些演示效果」「列出全部演示效果」 | 用纯文本逐项给出**名称和描述**。 |
| 「有没有某种演示效果」「有没有纸片折叠的演示」 | 只列匹配项的**名称和描述**。没有匹配时说明当前演示库未收录。 |
| 「查看纸片信使」「给我看看水面演示」 | 给出直达对应场景的可点击 URL，链接文字用演示中文名称。 |
| 「查看全部演示效果」「打开 API Demo 演示库」 | 只给一个指向 API Demo 入口列表的可点击 URL。 |

文字查询不构建、不启动服务、不附链接。描述可精简，保留可见效果和主要交互。用户同时要求介绍和查看时，附上相应链接。查看请求有多个可能的匹配项时，先列出候选名称和简述请用户选择。明确点名多项时，分别给出直达链接。

## 生成查看链接

从仓库根目录按 [Deployment.md](../../Deployment.md#环境与工具版本) 核对 Flutter 与 Python。按需运行 [preview.py](scripts/preview.py)，单项示例中的 `paperCourier` 替换为实际效果键，多个键用空格分隔。

```sh
# 查看指定演示
python3 -B Skills/brief-search/scripts/preview.py --demo paperCourier

# 查看全部演示的入口列表
python3 -B Skills/brief-search/scripts/preview.py --all
```

按[临时目录占用与清理](../../AGENTS.md#临时目录占用与清理)登记预览占用。每次查看都运行脚本获取当前链接。列表和单项演示共用同一个本机服务。脚本核对工程、资源、本地 engine2d 依赖和服务状态，复用已有服务时直接返回地址，跳过构建和清理。

需要构建时，脚本直接在原 `apidemo/` 中编译 `lib/main.dart`，用 `--output` 将 Web 产物写到 `Tools/Agent/brief-search/preview-*/web/`。构建成功并核对清单和预览图后，立即调用 [clean_apidemo.py](../brief-make/scripts/clean_apidemo.py) 清理原工程的构建缓存、平台临时文件和生成材质，再从独立的 Web 产物目录启动服务。构建或资源核对失败时保留原工程缓存供排查。清理失败时报告错误并停止启动服务。

`pubspec.yaml` 直接声明上级目录的 `../briefs.json` 和各张 `../<效果键>.webp`。无需复制工程、创建资源副本或软链接。若提示预览图未打包，核对清单文件名和资源声明。根路径加载演示库，`?demo=效果键` 调用 [场景注册表](../../Templates/style/catalog/briefs/apidemo/lib/catalog.dart) 中对应的 `launch`。页面内的 `#/demo/...` 只用于导航记录。

使用脚本实际输出的地址，确认页面能独立打开并显示目标场景或列表，再用 Markdown 链接回复。若入口缺失或加载失败，说明具体原因，避免发送无效地址或用源码、截图代替演示。

发出链接后保留服务和占用登记供用户查看，复用服务时沿用对应实例的登记。核实实例退出、临时构建已清理后再注销。请求链接、加载页面或资源、点击、拖动、滚动、按键以及切回标签页都会重新计时。所有页面连续 **10 分钟** 没有访问或操作时，服务自动退出并清理本次临时构建。仅保持页面打开不会续期。旧链接失效时重新运行脚本获取新链接。
