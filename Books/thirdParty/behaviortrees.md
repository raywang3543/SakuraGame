# Behavior Trees editor

`ThirdParty/BehaviorTrees` provides a visual behavior tree editor, CLI and MCP server. Design decision logic for NPCs, enemies and bots, then pass it to the application's behavior tree runtime. The local MCP package is version 0.2.0. [Project guide](https://github.com/raywang3543/BehaviorTrees/blob/e84a94d7810c3d790d099111817c77175674fca1/README.md) · [CLI and MCP package definition](https://github.com/raywang3543/BehaviorTrees/blob/68e1c3b4f98cc0fa9754d310ee4848241cdf79fc/packages/cli/package.json)

## Features

- **Design and maintain trees.** The modern editor uses React Flow. A project can contain multiple trees. Connect nodes on the canvas, arrange them automatically, edit properties and define custom composites, decorators, actions and conditions. Projects live in browser localStorage. This checkout has no accounts or cloud sync.
- **Import, export and convert.** Read and write Behavior3 JSON, export the current tree or whole project and import or export BehaviorTree.CPP v3/v4 XML. Conversion can report nodes without direct equivalents.
- **Validate and share.** The CLI and MCP check roots, dangling children, duplicate parents, cycles, decorator and leaf child constraints, unknown nodes and other issues. Share links encode the tree in a URL fragment so recipients can continue editing. [Editor guide](https://github.com/raywang3543/BehaviorTrees/blob/e84a94d7810c3d790d099111817c77175674fca1/apps/editor/README.md) · [CLI guide](https://github.com/raywang3543/BehaviorTrees/blob/99834639703f5b996f411aa43f99c530ba5a55cf/packages/cli/README.md)

## Startup

Use **Node.js 24.x** and **pnpm 10.30.1**. Default installation prepares local MCP and examples only. It requires no CLI build and skips the editor, Electron, website and development toolchain. Run these commands from the SakuraGame root.

```bash
cd ThirdParty/BehaviorTrees
pnpm install --frozen-lockfile
pnpm run mcp:test
```

The self-test calls six tools over stdio and mocks the guide API with a local HTTP service. Use the [MCP configuration](#connect-an-mcp-client) below to connect a client.

A previous full workspace install may leave dependencies behind. For a minimal install, stop the tool first. In the submodule root and in `apps/editor`, `apps/editor-desktop`, `apps/site`, `packages/cli`, `packages/devtools` and `packages/examples`, move existing `node_modules` directories outside the workspace. Repeat installation and self-test above. Keep the shared pnpm store and `ThirdParty/.electron/`. For a full workspace run `pnpm run setup:dev` in the submodule root.

Optional launchers below use paths relative to the SakuraGame root.

| Entry point | Command and access |
| --- | --- |
| Local web | Run `bash ThirdParty/BehaviorTrees/start-service.sh`. Default bind address is `127.0.0.1:7007`. Open `http://127.0.0.1:7007/editor`. The script accepts a port, runs `pnpm run setup:web` and starts Vite. |
| Electron desktop | Run `bash ThirdParty/BehaviorTrees/start-client.sh`. On first launch `pnpm run setup:desktop` prepares dependencies and builds the bundled pages. Once installed, run `pnpm run client` in the tool root to build and start. After editing web sources, refresh the desktop build from the project root with `pnpm --filter @behaviortrees/editor-desktop build`. |
| CLI | In `ThirdParty/BehaviorTrees` run `pnpm run setup:cli` and `pnpm --filter behaviortrees build`, then `node packages/cli/dist/cli.js --help`. |

[Web launcher](https://github.com/raywang3543/BehaviorTrees/blob/e84a94d7810c3d790d099111817c77175674fca1/start-service.sh) · [Desktop launcher](https://github.com/raywang3543/BehaviorTrees/blob/e84a94d7810c3d790d099111817c77175674fca1/start-client.sh)

## Usage

1. Open an example or create a project. Drag in `Priority` or `Sequence` to organize children. Use conditions to read game state and attach actions. Composites execute children in connection order.
2. Declare game-specific nodes in the library. For a patrol, try a custom condition `IsEnemyVisible` and action `Patrol`. Match the names registered at runtime.
3. Choose **Export → Export Current Tree → JSON → Download** for one tree or **Export Project** for multiple trees. Use **Import** to paste JSON or XML or choose a file.
4. In a SakuraGame Flutter game, put exported JSON in GameConfig's asset directory, register it as a Flutter asset and read it with `Behavior3TreeDefinition.load()`. Call `instantiate(customNodes: ...)` for a separate instance per character and run `tick()` in the host loop. [Editor controls](https://github.com/raywang3543/BehaviorTrees/blob/99834639703f5b996f411aa43f99c530ba5a55cf/apps/editor/src/components/layouts/editor-layout.tsx) · [GameAI runtime](../../Templates/project/packages/GameAI/lib/src/behavior3_tree.dart)

You can also validate and convert exported trees using the local CLI in the project directory. The conversion example prints to the terminal.

```bash
cd ThirdParty/BehaviorTrees
node packages/cli/dist/cli.js validate packages/examples/trees/enemy-patrol.json --json
node packages/cli/dist/cli.js convert packages/examples/trees/enemy-patrol.json --to btcpp-v4
```

## MCP integration and usage

### Connect an MCP client

After default installation in the submodule root, start `node mcp/server.mjs` over stdio from the MCP client. The local launcher bundles MCP in memory from source. Start the web editor separately if needed. For clients supporting `mcpServers`, replace the example path with an absolute path.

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

Upstream also provides `npx -y behaviortrees mcp` over stdio and Streamable HTTP at `https://www.behaviortrees.com/mcp`. Use the local configuration above to match your checkout. [Local MCP launcher](https://github.com/raywang3543/BehaviorTrees/blob/e84a94d7810c3d790d099111817c77175674fca1/mcp/server.mjs) · [Upstream setup](https://github.com/raywang3543/BehaviorTrees/blob/99834639703f5b996f411aa43f99c530ba5a55cf/packages/cli/README.md)

### Tools and parameters

| Tool | Parameters | Behavior |
| --- | --- | --- |
| `validate_tree` | Required `tree` as a JSON object, JSON string or BT.CPP XML string. | Return `valid`, detected trees and diagnostics by severity. Supports single trees and projects. |
| `create_editor_link` | Required `tree` as above. | Validate and return `url`, title and diagnostics. The link opens the upstream web editor. Import the original JSON into the local editor to work locally. |
| `convert_tree` | Required `tree`. Set `to` to `behavior3`, `btcpp-v4` or `btcpp-v3`. | Return converted text with diagnostics for compatibility issues. |
| `list_node_types` | `{}` | List built-in Behavior3 nodes, categories and default properties. |
| `get_example` | Optional `id` such as `enemy-patrol`. | List examples without an ID or return full JSON for the given ID. |
| `read_guide` | Optional `slug`. | List guides when omitted or return Markdown for the given slug. Even local MCP fetches upstream guides online. |

[MCP tool registration](https://github.com/raywang3543/BehaviorTrees/blob/99834639703f5b996f411aa43f99c530ba5a55cf/packages/cli/src/mcp.ts) · [Guide loader](https://github.com/raywang3543/BehaviorTrees/blob/99834639703f5b996f411aa43f99c530ba5a55cf/packages/cli/src/core/guides.ts)

### Example call

After connecting and initializing, get parameter definitions with `tools/list` and call `validate_tree`. The example declares `Patrol` as a custom action. After successful validation, reuse the same `tree` argument with `create_editor_link` or call `convert_tree` with the additional argument `"to": "btcpp-v4"`.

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
