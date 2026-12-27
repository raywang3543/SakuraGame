# 使用node搭建静态资源服务器

[English](README.md)

## 当前项目的 Web 目录

`start.sh` 使用本地 FileServer 源码，以脚本旁的 `apps/` 为网站根目录，默认端口为 `9000`。可从任意工作目录调用该脚本。

```text
apps/
└── tetris-web/       # 俄罗斯方块 Web 发布文件
    ├── index.html
    ├── main.dart.js
    ├── icons/
    │   ├── icon.webp  # 游戏库卡片首选图标
    │   └── icon.png   # PNG 原版
    ├── assets/
    └── canvaskit/
```

在本目录运行 `./start.sh` 启动服务；使用 `./start.sh --no-openbrowser` 可关闭自动打开浏览器。

Windows 在本目录执行 `npm install --omit=dev` 安装本地依赖，随后运行 `start.bat` 或 `start.bat --no-openbrowser`。两个平台均使用 `apps/` 作为游戏库根目录。

游戏地址为 `http://服务器局域网IP:9000/tetris-web/`。发布当前游戏时，按 [publish-game 技能](../Skills/publish-game/SKILL.md) 准备发布信息、构建、安装图标和归档。

## 局域网 HTTPS 与 WebGPU

在服务器上安装 Node.js 24 和 OpenSSL 3 或更高版本。确保终端能找到 `openssl`。在仓库根目录执行以下命令，把示例地址换成服务器的局域网 IPv4。省略地址时会选择本机所有私有 IPv4，也可用空格分隔多个地址。

```sh
npm --prefix GameHub run https:setup -- 192.168.1.10
./GameHub/start.sh --no-openbrowser
```

Windows 使用 `GameHub\start.bat --no-openbrowser`。已启动的服务需重启。没有证书时，启动脚本只提供 HTTP。配置后默认同时提供 HTTP 9000 和 HTTPS 9443。原 HTTP 地址不会重定向。两种地址的浏览器存储相互独立。

1. 通过隔空投送、USB 等可信渠道，将终端打印的 **`GameHub-CA.crt`** 传到自己管理的设备。核对 SHA-256 指纹。根证书会影响设备对其他网站的信任，请妥善保管签发密钥。不要分享整个目录、`ca.key` 或 `server.pem`。安装脚本不会修改任何设备的信任设置。
2. 在目标设备上将它安装为受信任的 CA。iPhone 和 iPad 安装描述文件后，还需在“设置 → 通用 → 关于本机 → 证书信任设置”中对该根证书开启[完全信任](https://support.apple.com/zh-cn/102390)。Android 在系统设置中搜索“安装证书”，选择 CA 证书。部分应用或 WebView 不接受用户安装的 CA。仅在自己信任的内网使用，停用后移除这张根证书。
3. 通过浏览器访问 `https://192.168.1.10:9443/_portal/webgpu.html`，确认没有证书警告且渲染测试通过，再进入游戏库。出现证书警告时检查设备信任、地址和时间，不要跳过警告。检测页只验证浏览器能力，具体游戏需使用[支持 WebGPU 的构建](../Tools/WebGPU/README.zh-CN.md)。普通局域网 HTTP 页面不具备安全上下文。
4. IP 更换或服务器证书到期前（有效期 365 天），重新执行签发命令并重启服务。保留用户主目录下的 `.sakuragame/gamehub-tls/`，即可沿用已信任的根证书。根证书有效期 10 年。如果电脑有多个网卡，优先显式填写游戏设备使用的地址。

在启动脚本后追加 `--https-port 9444` 可更改双协议模式的 HTTPS 端口。`--https -p 9443` 仅启动 HTTPS，适合在原 HTTP 服务旁单独运行。`--http-only` 仅启动 HTTP。HTTPS 端口被占用时会报告错误，请检查启动日志。不要将管理端口暴露到公网。联机游戏还需按 [GameNet 部署说明](../Books/packages/GameNet.md#websocket-relay-fallback) 为信令和中继配置 HTTPS/WSS。

## 可扩展游戏库

`start.sh` 启用 `--portal`，根目录显示电视版游戏库。游戏按最近一次成功发布时间倒序排列，全部放在同一个滚动网格中。布局随当前可见的游戏数量调整。单款游戏以横幅展示封面、简介和操作，两三款游戏使用大卡片。四款及以上时，当前结果中最近发布的游戏在首位展示简介和操作，其余游戏使用紧凑卡片。宽屏恰有四款时，首张横幅占满一行，下方三款并排。竖屏视口中，首页会旋转整个界面以保持横向布局。搜索和 2D/3D 分类覆盖全部游戏，支持键盘和浏览器可识别的标准手柄。无 JavaScript 时仍能直接访问全部游戏。

删除游戏和运行游戏库测试前，请先创建 [Skills 公共 Python 环境](../Skills/README.zh-CN.md#公共-python-环境)。仅浏览和游玩时，只需 Node.js 和 GameHub 依赖。

用键盘方向键、手柄方向键或左摇杆在游戏卡片间移动，亮框表示当前选中的卡片。按 **Enter**、**空格** 或手柄 **A** 进入卡片，默认选中「开始游戏」。用左右方向选择「开始游戏」「重做」或「删除」，再按确认执行。不可用的选项会自动跳过。按 **Esc** 或手柄 **B** 返回当前卡片的选框。删除确认框打开时，返回键先取消删除。

在支持网页全屏的浏览器中，点击游戏库右上角的全屏按钮或按 **F** 切换全屏。点击「开始游戏」后，游戏在同页 iframe 中打开。按 **F** 或点击游戏画面右侧的「⋮」菜单可切换全屏，按 **Esc** 可退出网页全屏。在输入框编辑文字时，F 键用于输入。

从「⋮」菜单选择「返回游戏库」或使用浏览器后退即可关闭游戏，保留全屏状态、搜索条件和原卡片位置。重新打开游戏会重新加载。直接访问游戏地址或在新标签页打开时，游戏会在独立页面中运行。嵌入式 WebView 和不支持网页全屏的浏览器也使用独立页面。

构建发布到 `apps/<游戏名>/` 后刷新首页即可看到新游戏。每次请求自动读取含 `index.html` 的真实子目录，跳过隐藏目录、暂存目录、符号链接及非游戏文件夹。标题和描述取自游戏 HTML，类型读取归档时移入发布目录的 `.build-deployment.json`。缺少类型的游戏显示在“全部游戏”。

排序优先读取 `.build-deployment.json` 中的 UTC `publishedAt`，新游戏使用第 4 步归档时的时间。发布记录没有有效时间字段时，使用记录文件的修改时间；没有记录时使用 `index.html` 的修改时间。同一时间按目录名稳定排序。

打开或刷新首页时，最新发布的游戏首次可见会从网格首位的中心弹出。原有卡片收紧让位，新卡片连同封面和文字用约 423 毫秒从小点放大，轻微倾斜后回弹，封面跟随弹起，边框短暂发光。只有一款时直接从横幅中心弹出，放大过程为 580 毫秒。整段约 940 毫秒，操作键盘、手柄或触屏可立即结束。开启「减少动态效果」时仅淡入。

浏览器按站点在 `localStorage` 的 `portal.seenReleases` 中记录游戏 ID 和发布时间，缺少 ID 时使用目录名。首次访问或连续发布多款时只播放最新一款，其余同时记为已展示。重新发布会再次触发，筛选、删除和从游戏返回不会重播。清除站点数据会重置记录，存储不可用时直接显示。

聚焦游戏卡片 250 毫秒后，游戏库以 35% 音量循环播放主背景音乐，切换曲目时交叉淡入淡出 600 毫秒。焦点在同一卡片内移动或移到工具栏时继续播放。进入游戏或页面转入后台时暂停。右上角扬声器开关记住静音偏好。浏览器限制自动播放时，点击开关或按方向键可唤起音乐，单独使用手柄可能无法取得首次播放授权。

新游戏在 `project/plans/manifest.json` 中填写 `"mainBgm": "music/theme.mp3"`，发布流程将其写入 `.build-deployment.json`。已有游戏可直接在发布记录补充该字段。路径相对于 `apps/<游戏名>/assets/packages/game_asset/assets/shared/audio/`，支持 MP3、WAV 和 OGG。各段以字母、数字、下划线或连字符开头，后续还可用空格和点。游戏库遇到未配置、文件缺失、符号链接或无法解码的曲目时保持静音。

游戏库从 `apps/<游戏名>/icons/` 依次选择 `icon.webp`、`icon.png`、`icon.svg`、`icon.jpg`，例如 `/tetris-web/icons/icon.webp`。发布技能会在构建后安装 512×512 的透明底 WebP 和 PNG，保留 Flutter 的 `Icon-*.png`。手动替换 Web 包时也要带上卡片图标。

`icons/site/` 存放网站标识、favicon 和缺少游戏图标时使用的默认图标 `/icons/site/icon.webp`。

网站 CSS/JS/本地标题字体在 `public/portal/`，通过 `/_portal/` 提供；图标合集可从 `/_portal/icons.zip` 下载。标题字体 Noto Sans SC Black 使用 SIL OFL，许可随资源发布为 `/_portal/OFL.txt`。

游戏路径继续沿用原地址；`/icons/`、`/_portal/` 是首页资源保留前缀。直接运行通用 `server` 时不启用游戏库，需显式传 `--portal`。

在 `GameHub/` 运行 `node --test src/*.test.js` 检查游戏库、首页和音乐播放逻辑。

## 安装

```bash
npm install yumu-static-server -g
```

## 使用

```bash
server  # 会在当前目录下启动一个静态资源服务器，本地源码默认端口为9000

server -p[port] 3000  # 会在当前目录下启动一个静态资源服务器，端口为3000

server -i[index] index.html  # 设置文件夹在默认加载的文件

server -c[charset] UTF-8  # 设置文件默认加载的字符编码

server -cors  # 开启文件跨域

server -h[https]  # 开启https服务

server --openindex  # 是否打开默认页面

server --no-openbrowser  # 关闭自动打开浏览器
```

## 基本功能

1. 启动静态资源服务器
2. 端口可配置
3. 字符编码可配置
4. 文件夹下默认加载文件可配置
5. 是否跨域可配置
6. 开启https服务

## TODO

- [x] 引入 Handlebars 编译模板
- [x] 支持文件是否跨域
- [x] 支持https服务
