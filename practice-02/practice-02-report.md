# 实践课2：组织建仓与源码分析

- 姓名拼音：tangyu
- 学号：202430224095
- 日期：2026-11-26
- 个人作业仓库：https://github.com/wudanzhangsanfeng/practice
- 小组代码仓库：https://github.com/applerere/pi-hunnu-2026

## 一、源码获取

小组组织仓库 fork 已完成：课程仓库 `hunnuOpenSourceSoftware2026/pi-hunnu-2026` 的 fork 位于小组组织 `applerere` 下，仓库名保持 `pi-hunnu-2026`。

本人 clone 地址（Issue 中以文本形式提供）：

```text
https://github.com/applerere/pi-hunnu-2026.git
```

下载与确认命令：

```powershell
git clone --branch main https://github.com/applerere/pi-hunnu-2026.git
cd pi-hunnu-2026
Get-Location
git remote -v
git branch --show-current
git rev-parse HEAD
git status --short
```

本机记录：

| 项目 | 值 |
|---|---|
| 本地目录 | `D:\github_repositories\practice\practice-02\pi-hunnu-2026` |
| origin | `https://github.com/applerere/pi-hunnu-2026.git`（另有 upstream 指向课程仓库，仅用于对照） |
| 当前分支 | `main` |
| 完整提交编号 | `c3cc91632d0a1950fb122605b190233f2aa0006e` |
| 工作区状态 | 干净（`git status --short` 无输出） |

> 截图 S1（`images/S1.png`）：终端中显示当前目录、`git remote -v`、当前分支、提交编号和 `git status --short` 的结果。
> 截图 S2（`images/S2.png`）：源码目录截图（`packages` 下 11 个模块目录）。

![S1](images/S1.png)
![S2](images/S2.png)

## 二、构建顺序

根目录的 `npm run build` 读取根 `package.json` 的 `build` 脚本，按固定顺序逐包构建：

```text
telemetry → schema → chord → tui → codemode → mcp → ai → durable → env → agent → coding-agent
```

`build:offline` 与 `build` 顺序相同，唯一区别是 `ai` 使用 `build:offline`（跳过联网刷新模型目录数据）。有两个包的构建明显比其他包复杂：

- **ai**：`build` = `generate-models`（运行 `catalog/generate.ts --strict` 联网刷新模型目录数据，写入 `src/providers/data/`，该目录被 gitignore）→ `build:offline`（`check:model-data` → `tsc -p tsconfig.build.json` → 清理 `dist/providers/data` → 把 `src/providers/data` 拷入 `dist/providers`）。
- **coding-agent**：`build` = `build:unbundled`（`tsc` 产出 `dist/`，`scripts/package-files.mjs` 为 `dist/cli.js`、`dist/rpc-entry.js` 加可执行头，`copy-assets` 拷贝主题 JSON、PNG 与 export-html 模板）→ `node ../../scripts/build-coding-agent-bundle.mjs`（esbuild 把 `dist/cli.js`、`index.js`、`rpc-entry.js` 打包为 `dist/bundle/`，拆分 chunks；懒加载 OAuth 流、Bedrock、图片缩放与 codemode worker；生成 `cli.js` 启动器，`bin.pi` 指向 `dist/bundle/cli.js`）。

不在根构建链中的额外构建：`tui` 的原生模块（`build:native:darwin/linux/win32`）、`env` 的 Rust daemon（`build:daemon`，cargo 编译）。

## 三、模块分析表

表中"直接依赖"只统计各包 `dependencies` 中的内部包（`@earendil-works/*`，均为 workspace 1.5.2）；`devDependencies` 与 `peerDependencies` 单独说明，不计入依赖图。

| 子文件夹 | 代码主要实现什么功能 | 本模块 build 执行什么、生成什么 | 直接依赖哪些内部模块 | 依据文件或代码位置 |
|---|---|---|---|---|
| `telemetry` | 厂商无关的遥测契约：span/event/metric 类型、参考适配器（InMemoryTelemetryContext）、一致性测试；为 ai、chord、durable 提供统一的 tracing 接口 | `tsc -p tsconfig.build.json` → `dist/`（.js + .d.ts + sourcemap），含 `./render`、`./testing` 子路径 | 无 | `packages/telemetry/package.json`（scripts.build、无 dependencies） |
| `schema` | 无 eval 的 JSON Schema 校验（draft 2020-12 与 7），把 schema 编译为普通闭包；提供 `obj/str/num` 等构建器与 `Static` 类型推导 | `tsc -p tsconfig.build.json` → `dist/`（含 `./formats` 子路径） | 无 | `packages/schema/package.json`（scripts.build、无 dependencies） |
| `chord` | 跨进程对象运行时：契约、facet 插件、文档/store（含 SQLite）、links、插件热重载、HTTP/workers/web/TUI 客户端 | `tsc -p tsconfig.build.json` → `dist/`（多子路径导出：http、workers、plugins、app、web、react、tui、sqlite 等） | `pi-schema`、`pi-telemetry` | `packages/chord/package.json`（dependencies；peerDependencies 中 esbuild/react/ws 均为 optional） |
| `tui` | 终端 UI 库：差分渲染、文本编辑器、组件；含原生剪贴板模块（darwin/linux/win32） | `tsc -p tsconfig.build.json` → `dist/`；原生部分另有 `build:native:*`（不在根链） | 无（外部 deps：get-east-asian-width、marked、marked-cjk-friendly） | `packages/tui/package.json`（scripts.build、build:native:*） |
| `codemode` | QuickJS-WASM 沙箱内执行 JavaScript，唯一能力是调用注入的工具；含 `./portable`、`./cloudflare`、`./worker` 入口 | `tsc -p tsconfig.build.json` → `dist/` | 无（外部 deps：quickjs-wasi） | `packages/codemode/package.json`（scripts.build、dependencies） |
| `mcp` | 独立的 Model Context Protocol 客户端（连接 MCP server，含 `./oauth`、`./testing` 子路径） | `tsc -p tsconfig.build.json` → `dist/` | 无（外部 deps：cross-spawn） | `packages/mcp/package.json`（scripts.build、dependencies） |
| `ai` | 统一多提供商 LLM API：provider 集合与认证解析、流式事件（text/thinking/toolcall）、工具调用与参数校验、图像输入/生成、分类器模型、成本统计、`pi.ai.request` 遥测 span | `generate-models`（联网刷新模型目录数据到 `src/providers/data/`）→ `build:offline`（check:model-data → tsc → 清理并拷贝数据到 `dist/providers`） | `pi-schema`、`pi-telemetry` | `packages/ai/package.json`（scripts.build/build:offline）；`packages/ai/catalog/generate.ts` |
| `durable` | 持久化会话/任务/文档运行时：Harness、Conversation、Entry、Task、Submission、compaction、subagent、signals；多种 storage（memory/SQLite/JSONL/IndexedDB/Durable Object） | `tsc -p tsconfig.build.json` → `dist/` | `chord`、`pi-ai`、`pi-codemode`、`pi-schema`、`pi-telemetry` | `packages/durable/package.json`（dependencies）；README 开头 "Built on pi-ai … and chord" |
| `env` | Durable 的远程执行环境：Rust daemon（经 SSH 部署，在远端执行文件操作/命令）+ `RemoteExecutionEnv`/`LocalExecutionEnv` 客户端；可选 listFiles、终端、进程 | `tsc -p tsconfig.build.json` → `dist/`（daemon 用 `build:daemon` cargo 编译，不在根链） | `chord`、`pi-durable` | `packages/env/package.json`（scripts.build/build:daemon、dependencies） |
| `agent` | 通用 agent 运行时：agent 循环、工具调用、状态管理、传输抽象（transport）、附件支持（包名 `pi-agent-core`） | `tsc -p tsconfig.build.json` → `dist/` | `pi-ai`、`pi-schema` | `packages/agent/package.json`（scripts.build、dependencies） |
| `coding-agent` | 交互式编码 agent CLI：TUI 交互、工具（read/bash/edit/write）、session 管理、extensions/skills/packages、print/JSON/RPC 模式、SDK | `build:unbundled`（tsc → dist + 资产拷贝 + 可执行头）→ `build-coding-agent-bundle.mjs`（esbuild 打包到 `dist/bundle/`） | `pi-agent-core`、`pi-ai`、`pi-codemode`、`pi-mcp`、`pi-tui` | `packages/coding-agent/package.json`（scripts.build、dependencies、bin.pi）；`scripts/build-coding-agent-bundle.mjs` |

## 四、模块层级与依赖关系图

箭头统一为"使用方 → 被依赖方"。层级划分依据：按"被依赖深度"从下往上分层——无任何内部依赖的包为底层；只依赖底层的为接入层；被多个上层依赖、且自身也依赖接入层的为运行时层；最上层的 CLI 为应用层。

图源（Mermaid，GitHub 可直接渲染；也可在 draw.io 中导入此代码编辑）：

```mermaid
flowchart TB
  subgraph L5["应用层"]
    CA["coding-agent"]
  end
  subgraph L4["运行时层"]
    AG["agent"]
    DU["durable"]
    ENV["env"]
  end
  subgraph L3["接入层"]
    AI["ai"]
    CH["chord"]
  end
  subgraph L2["独立能力层（无内部依赖）"]
    TUI["tui"]
    CM["codemode"]
    MCP["mcp"]
  end
  subgraph L1["基础层（无内部依赖）"]
    TEL["telemetry"]
    SCH["schema"]
  end

  CA --> AG
  CA --> AI
  CA --> CM
  CA --> MCP
  CA --> TUI
  AG --> AI
  AG --> SCH
  DU --> CH
  DU --> AI
  DU --> CM
  DU --> SCH
  DU --> TEL
  ENV --> CH
  ENV --> DU
  AI --> SCH
  AI --> TEL
  CH --> SCH
  CH --> TEL
```

说明：

- **开发依赖不计入**：各包 `devDependencies`（vitest、@types/node、typebox 等）只用于测试与类型，不进入运行时依赖图。
- **可选依赖已区分**：`chord` 的 `esbuild`、`react`、`ws` 是 optional `peerDependencies`，只在对应子路径（`./plugins`、`./react`、`./http`）被使用时才需要，因此图中不画。
- `tui`、`codemode`、`mcp` 三个包没有任何内部依赖，是彼此独立的通用能力包，被上层按需选用。

## 五、三个问题的回答

### 1. 根目录与子模块中的 `npm run build` 分别读取什么配置、执行什么工作？

- **根目录**：`npm run build` 读取根 `package.json` 的 `scripts.build`，内容是一串 `cd packages/<模块> && npm run build` 的显式命令链。它不做依赖拓扑计算，也不使用 `npm run build --workspaces`；依赖安装由根 `workspaces` 配置统一完成（一次 `npm install --ignore-scripts` 装齐所有包，内部包在根 `node_modules` 下以符号链接解析）。
- **子模块**：读取各自的 `package.json` 的 `scripts.build`。绝大多数模块执行 `tsc -p tsconfig.build.json`：`tsconfig.build.json` 继承根 `tsconfig.base.json`（target ES2024、module Node16、`declaration`/`sourceMap` 开启），设置 `rootDir: src`、`outDir: dist`，生成 `dist/` 下的 `.js`、`.d.ts` 与 sourcemap。`ai` 与 `coding-agent` 例外：`ai` 先联网刷新模型目录数据再编译并拷贝数据；`coding-agent` 在编译后还要用 esbuild 打包出 `dist/bundle/`。

### 2. 构建顺序和模块依赖有什么关系？相邻构建的模块是否一定互相依赖？

构建顺序大体遵循依赖的拓扑序：被依赖的包必须先构建，因为上层包编译时按 `paths` 直接读取依赖包的 `dist/*.d.ts` 声明文件。例如 `packages/agent/tsconfig.build.json` 的 `paths` 指向 `../ai/dist/index.d.ts`，`packages/coding-agent/tsconfig.build.json` 的 `paths` 指向 `../agent/dist/index.d.ts`、`../ai/dist/index.d.ts`、`../tui/dist/index.d.ts` 等——依赖包没先构建，上层包就找不到声明文件而编译失败。

但相邻构建的模块不一定互相依赖：

- `telemetry` 与 `schema` 相邻构建，但两者互不依赖；
- `tui`、`codemode`、`mcp` 三连相邻，两两之间没有任何依赖；
- `chord` 排在 `tui`/`codemode`/`mcp` 之后，但它只依赖 `schema` 和 `telemetry`，与这三者无关。

也就是说，这个顺序是人工维护的"安全顺序"——保证每个包构建时其依赖已产出 `dist`，而不是自动推导的拓扑排序；顺序相邻不代表有依赖，有依赖也不一定紧邻（如 `chord` 依赖的 `schema` 隔了好几个包）。

### 3. 选择一条涉及至少三个模块的依赖路径，说明这些模块如何分工。

路径：`coding-agent → agent → ai → schema`（4 个模块，箭头为使用方 → 被依赖方）。

- **coding-agent**：最上层应用，负责 CLI/TUI 交互界面、装配内置工具（read/bash/edit/write）、管理会话与扩展/技能加载；每一轮对话都交给 agent 驱动。
- **agent**（`pi-agent-core`）：agent 运行时循环——把上下文发给模型、接收工具调用、执行工具、把结果写回上下文继续下一轮，并维护会话状态与传输抽象。
- **ai**（`pi-ai`）：统一多提供商 LLM API——负责各提供商的认证、请求与流式事件（文本/思考/工具调用增量），并用 `validateToolArguments` 校验工具调用参数。
- **schema**（`pi-schema`）：最底层的基础设施——无 eval 的 JSON Schema 编译器，把 schema 编译成普通闭包，供工具参数、结构化输出、信号/文档等校验使用；`ai` 的工具参数校验就建立在它之上。

各层单向向下依赖，底层（schema）不感知任何上层业务，这正是分层清晰、可独立测试与替换的体现。

## 六、本人重点分析的模块

重点分析：`agent`、`ai`、`coding-agent`（构建链核心三段，也是后续团队开发最常改动的部分）；其余 8 个模块逐一核对了 `package.json`、README 与构建脚本，确保表中信息均有文件依据。

## 七、与作业清单的差异说明

本版本（提交 `c3cc916`）在清单 11 个目录之外，还包含：

- `packages/evals`（`@earendil-works/pi-evals`，评测工具，无独立 build 脚本，不在根构建链中）；
- `apps/p2`（插件应用，独立检查与测试，不在根构建链中）。

两者均未纳入上面的分析表。

## 附录：关键文件位置索引

| 内容 | 位置 |
|---|---|
| 根构建链（build / build:offline） | 根 `package.json` → `scripts.build`、`scripts.build:offline` |
| 各包构建脚本 | `packages/<模块>/package.json` → `scripts.build` |
| TS 公共配置 | `tsconfig.base.json`；各包 `tsconfig.build.json` |
| ai 模型目录生成 | `packages/ai/catalog/generate.ts`（`scripts.generate-models`、`hydrate-model-data`） |
| coding-agent 打包 | `scripts/build-coding-agent-bundle.mjs` |
| 构建流程说明 | 根 `README.md` → Development 一节（`npm run build # Refresh model data, then build all packages`） |
