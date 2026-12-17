# Behavior Trees 行为树编辑器

`ThirdParty/BehaviorTrees` 是行为树的可视化编辑器、命令行工具和 MCP 服务。用它可以为 NPC、敌人和机器人设计决策逻辑，将同一份逻辑交给应用的行为树运行时。当前本地 MCP 包版本为 0.2.0。[项目说明](https://github.com/raywang3543/BehaviorTrees/blob/e84a94d7810c3d790d099111817c77175674fca1/README.md) · [CLI 和 MCP 包定义](https://github.com/raywang3543/BehaviorTrees/blob/68e1c3b4f98cc0fa9754d310ee4848241cdf79fc/packages/cli/package.json)

## 项目功能与作用

- **设计与维护行为树。** 现代编辑器基于 React Flow。一个项目可包含多棵树，支持画布连线、自动布局、节点属性和自定义组合、装饰、动作、条件节点。项目保存在浏览器的 localStorage；本地这份代码不含账号与云同步。
- **导入、导出与转换。** 编辑器读写 Behavior3 JSON，可导出当前树或整个项目，也可导入和导出 BehaviorTree.CPP v3/v4 XML。转换可能对无法直接对应的节点给出诊断。
- **校验与交接。** CLI 和 MCP 校验根节点、悬空子节点、重复父节点、循环、装饰节点与叶节点的子节点约束、未知节点等。分享链接把树编码在 URL 片段中，接收者打开链接后可继续编辑。[编辑器说明](https://github.com/raywang3543/BehaviorTrees/blob/e84a94d7810c3d790d099111817c77175674fca1/apps/editor/README.md) · [CLI 说明](https://github.com/raywang3543/BehaviorTrees/blob/99834639703f5b996f411aa43f99c530ba5a55cf/packages/cli/README.md)

## 启动方式

使用 **Node.js 24.x** 和 **pnpm 10.30.1**。默认安装只准备本地 MCP 和示例树，无需构建 CLI，也不会安装编辑器、Electron、官网或开发工具链。以下命令从 SakuraGame 仓库根目录执行。

```bash
cd ThirdParty/BehaviorTrees
pnpm install --frozen-lockfile
pnpm run mcp:test
```

自检通过 stdio 调用六个工具，使用本地 HTTP 服务模拟指南接口。接入客户端时使用下方的 [MCP 配置](#接入-mcp-客户端)。

如果之前装过完整工作区，直接执行安装命令可能保留原有依赖。要恢复精简安装，先停止工具，将子模块根目录以及 `apps/editor`、`apps/editor-desktop`、`apps/site`、`packages/cli`、`packages/devtools`、`packages/examples` 下已有的 `node_modules` 移到工作区外，再按上面的命令安装和自检。无需清理 pnpm 共享存储或 `ThirdParty/.electron/`。需要完整工作区时，在子模块根目录运行 `pnpm run setup:dev`。

以下可选入口的脚本路径相对于 SakuraGame 仓库根目录。

| 入口 | 命令与访问方式 |
| --- | --- |
| 本地网页 | `bash ThirdParty/BehaviorTrees/start-service.sh`。默认监听 `127.0.0.1:7007`，打开 `http://127.0.0.1:7007/editor`。脚本可接收一个端口参数，会执行 `pnpm run setup:web` 并运行 Vite。 |
| Electron 桌面 | `bash ThirdParty/BehaviorTrees/start-client.sh`。首次通过 `pnpm run setup:desktop` 准备依赖并构建内置页面。安装后也可在工具根目录用 `pnpm run client` 构建并启动。改动网页源码后可在项目根用 `pnpm --filter @behaviortrees/editor-desktop build` 刷新桌面构建。 |
| CLI | 在 `ThirdParty/BehaviorTrees` 执行 `pnpm run setup:cli` 与 `pnpm --filter behaviortrees build`，然后运行 `node packages/cli/dist/cli.js --help`。 |

[网页启动脚本](https://github.com/raywang3543/BehaviorTrees/blob/e84a94d7810c3d790d099111817c77175674fca1/start-service.sh) · [桌面启动脚本](https://github.com/raywang3543/BehaviorTrees/blob/e84a94d7810c3d790d099111817c77175674fca1/start-client.sh)

## 使用方法

1. 在编辑器打开一个案例或新建项目。拖入 `Priority` 或 `Sequence` 组织子节点，用条件节点读取游戏状态，再接动作节点。组合节点按连线定义的子节点顺序执行。
2. 在节点库声明并使用游戏专属节点。例如为巡逻设计自定义条件 `IsEnemyVisible` 和动作 `Patrol`。节点名称应与游戏运行时的注册名称一致。
3. 选 **Export → Export Current Tree → JSON → Download** 导出单树。需要同时保存多棵树时使用 **Export Project**。已有 JSON 或 XML 可用 **Import** 粘贴或选文件导入。
4. 在 SakuraGame 的 Flutter 游戏中，可将导出 JSON 放到 GameConfig 的资源目录，登记 Flutter 资产后用 `Behavior3TreeDefinition.load()` 读取。调用 `instantiate(customNodes: ...)` 为每个角色构造独立实例，再由宿主循环调用 `tick()`。[编辑器操作入口](https://github.com/raywang3543/BehaviorTrees/blob/99834639703f5b996f411aa43f99c530ba5a55cf/apps/editor/src/components/layouts/editor-layout.tsx) · [GameAI 运行时](../../Templates/project/packages/GameAI/lib/src/behavior3_tree.dart)

也可以在项目目录用本地 CLI 校验和转换已导出的树。转换示例将结果打印到终端。

```bash
cd ThirdParty/BehaviorTrees
node packages/cli/dist/cli.js validate packages/examples/trees/enemy-patrol.json --json
node packages/cli/dist/cli.js convert packages/examples/trees/enemy-patrol.json --to btcpp-v4
```

## MCP 支持与调用方法

### 接入 MCP 客户端

在子模块根目录完成默认安装后，MCP 客户端可通过 stdio 执行 `node mcp/server.mjs`。本地启动器会从源码在内存中打包 MCP，网页编辑器可单独启动。下面是支持 `mcpServers` 格式的客户端配置示例，路径须换成实际的绝对路径。

```json
{
  "mcpServers": {
    "behaviortrees": {
      "command": "node",
      "args": ["/path/to/SakuraGame/ThirdParty/BehaviorTrees/mcp/server.mjs"]
    }
  }
}
```

上游也提供 `npx -y behaviortrees mcp` 的 stdio 入口，以及地址为 `https://www.behaviortrees.com/mcp` 的 Streamable HTTP 入口。希望与本地 checkout 一致时，用上面的本地配置。[本地 MCP 启动器](https://github.com/raywang3543/BehaviorTrees/blob/e84a94d7810c3d790d099111817c77175674fca1/mcp/server.mjs) · [上游接入方式](https://github.com/raywang3543/BehaviorTrees/blob/99834639703f5b996f411aa43f99c530ba5a55cf/packages/cli/README.md)

### 工具及参数

| 工具名 | 参数 | 行为 |
| --- | --- | --- |
| `validate_tree` | `tree` 必填，可传 JSON 对象、JSON 字符串或 BT.CPP XML 字符串。 | 返回 `valid`、识别出的树及分级诊断。可验证单树和项目。 |
| `create_editor_link` | `tree` 必填，格式同上。 | 校验并返回 `url`、标题和诊断。链接打开上游网页编辑器。需要留在本地编辑时，可把原始 JSON 文件导入本地编辑器。 |
| `convert_tree` | `tree` 必填，`to` 取 `behavior3`、`btcpp-v4` 或 `btcpp-v3`。 | 返回转换后的文本，存在兼容性问题时附带诊断。 |
| `list_node_types` | `{}` | 列出内置 Behavior3 节点、类别及默认属性。 |
| `get_example` | 可选 `id`，如 `enemy-patrol`。 | 省略 ID 时列出案例，指定 ID 时返回完整 JSON。 |
| `read_guide` | 可选 `slug`。 | 省略时列出指南，指定时返回 Markdown。即使用本地 MCP，此工具也会联网读取上游指南。 |

[MCP 工具注册源码](https://github.com/raywang3543/BehaviorTrees/blob/99834639703f5b996f411aa43f99c530ba5a55cf/packages/cli/src/mcp.ts) · [指南读取源码](https://github.com/raywang3543/BehaviorTrees/blob/99834639703f5b996f411aa43f99c530ba5a55cf/packages/cli/src/core/guides.ts)

### 调用示例

客户端连接并完成初始化后，先用 `tools/list` 获取参数定义，再调用 `validate_tree`。下例将 `Patrol` 声明为自定义动作。校验成功后，可用相同的 `tree` 参数调用 `create_editor_link`，或为 `convert_tree` 增加 `"to": "btcpp-v4"`。

```json
{
  "jsonrpc": "2.0",
  "id": 2,
  "method": "tools/call",
  "params": {
    "name": "validate_tree",
    "arguments": {
      "tree": {
        "title": "Guard",
        "root": "patrol",
        "nodes": {"patrol": {"name": "Patrol"}},
        "custom_nodes": [{"name": "Patrol", "category": "action"}]
      }
    }
  }
}
```
