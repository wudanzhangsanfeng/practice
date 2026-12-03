# 实践课5：Pi Agent 工具调用与会话恢复

- 姓名拼音：tangyu
- 学号：202430224095
- 日期：2026-12-03
- 个人作业仓库：https://github.com/wudanzhangsanfeng/practice
- 小组代码仓库：https://github.com/applerere/pi-hunnu-2026

> 实验版本：小组仓库 `main` 分支提交 `c3cc91632d0a1950fb122605b190233f2aa0006e`；  
> 本地编译产物运行：`node .\packages\coding-agent\dist\cli.js`（版本 `1.5.2`，已在实践课 3/4 构建验证通过）。

## 一、实验准备：创建 handoff.txt

在小组仓库克隆目录 `D:\github_repositories\practice\practice-02\pi-hunnu-2026` 创建 `handoff.txt`，内容两行（标识 `orchid-5827` 为本次实验随机生成，替代作业示例中的 `river-731`）：

```text
待办：补充 README 的启动说明
启动命令：npm run demo -- --profile orchid-5827
```

文件位置：仓库根目录 `handoff.txt`（与 `package.json` 同级），确保 `read` 工具以“当前目录”即可定位。

## 二、A 阶段：单轮交互与工具调用

在新会话中输入：

```text
请用 read 工具读取当前目录的 handoff.txt，原样告诉我待办和启动命令。
```

### 实验记录

- 工具调用：`read` 被调用 1 次（读取 `handoff.txt`）
- `[P4]` 日志（按出现顺序）：

```text
[P4] Agent 即将请求模型
[P4] 工具结果已加入上下文
[P4] Agent 即将请求模型
```

- 模型调用轮数：**2 轮**。第 1 轮模型决定调用 `read`；工具结果写回上下文后，第 2 轮模型基于结果作答。
- Pi 的最终回复：

```text
handoff.txt 内容如下：

- 待办：补充 README 的启动说明
- 启动命令：`npm run demo -- --profile orchid-5827`
```

交接单内容被原样读出并如实复述，未编造。会话 A 的凭证保存在小组仓库工作区的会话目录中（`-p` 默认持久化会话）。

> 截图 S1（`practice-05-images/S1.png`）：终端运行 `node .\packages\coding-agent\dist\cli.js` 启动 Pi，发送上述提问，并显示两轮模型请求/工具结果日志与最终回复。

![S1](practice-05-images/S1.png)

### 图 1：单轮工具调用的代码级时序图

五条生命线：用户、交互与会话层、Agent 执行层、模型请求层、read 工具。箭头与注释标注真实文件与函数/语句；虚线自调用或 `//` 注释标出同层跨文件调用。

```mermaid
sequenceDiagram
    autonumber
    participant U as 用户
    participant UI as 交互与会话层<br/>interactive-mode.ts / Session
    participant AG as Agent 执行层<br/>agent.ts / agent-loop.ts
    participant AI as 模型请求层<br/>ai 适配器
    participant M as 远端模型服务<br/>HTTPS 流式返回
    participant RW as read 工具<br/>core/tools/read.ts

    U->>UI: 输入提问并回车<br/>onSubmit(text) @3326<br/>普通文本（非命令）
    UI->>AG: session.prompt(text) @3494<br/>Agent.prompt(input) @agent.ts:382<br/>runPromptMessages @agent.ts:441<br/>runAgentLoop(...) @agent.ts:446
    AG->>AI: [P4] Agent 即将请求模型 @agent-loop.ts:411<br/>await streamFunction(model, llmContext, {...}) @413
    AI->>M: 请求（包含当前上下文），流式返回 text / toolcall 增量
    M-->>AI: toolcall 增量（要求调用 read 工具）
    AI-->>AG: 交给 runLoop 处理工具调用
    AG->>RW: executeToolCalls 执行内置 read<br/>read.ts: fs.readFile（整体读入）<br/>或 createReadStream（流式 readLocalFileChunks）
    RW-->>AG: 工具结果 result（handoff.txt 内容）
    AG->>AG: currentContext.messages.push(result) @284<br/>[P4] 工具结果已加入上下文 @285
    AG->>AI: 第 2 轮 streamFunction（上下文已带工具结果）<br/>[P4] Agent 即将请求模型 @411
    AI->>M: 第 2 次请求，携带工具结果
    M-->>AI: 最终文本回复
    AI-->>UI: processEvents → message_update @3649（流式渲染）→ message_end @3685<br/>streamingComponent.updateContent(msg, false)
    UI->>U: 用户看到最终回复（含 handoff.txt 内容）
```

关键位置说明：

| 层 | 文件与位置 | 作用 |
|---|---|---|
| 输入入口 | `packages/coding-agent/src/modes/interactive/interactive-mode.ts:3326` | `this.defaultEditor.onSubmit = async (text) => {...}`，命令（`/new` 等）直接分支返回，普通文本进入会话 |
| 启动循环 | `packages/agent/src/agent.ts:382` → `:441` → `:446` | `Agent.prompt()` → `runPromptMessages()` → `runAgentLoop(messages, contextSnapshot, loopConfig, processEvents, signal, streamFunction)` |
| 模型与文件边界 | `packages/agent/src/agent-loop.ts:411-413`（请求模型）；`packages/coding-agent/src/core/tools/read.ts:69-70,301-308`（读文件） | `streamFunction` 经 ai 适配器与远端模型服务交互；`read` 支持 `createReadStream`（流式）与 `fs.readFile`（整体读入后切片），本次小文件按整体读取 |
| 显示回复 | `interactive-mode.ts:3649`、`:3685` | `message_update` 流式渲染内容与工具调用组件；`message_end` 调用 `updateContent(msg, false)` 完成最终回复展示 |

## 三、B 阶段：恢复旧会话 vs 新建会话

先退出 Pi，再分别用 `-c`（恢复 A 阶段会话）和不带 `-c`（新建会话）启动，输入**完全相同**的话：

```text
接着上次的待办，给 README 起草一条启动说明，写出交接单里的完整启动命令。只用这次会话已有的信息。不要调用工具。如果缺少命令，请直接说明。
```

### B1：恢复旧会话（`-c`）

启动命令：`node .\packages\coding-agent\dist\cli.js -c`

实际回复（未调用任何工具，无「工具结果已加入上下文」日志）：

```text
交接单里已有完整启动命令，可以直接起草。

README 启动说明草稿：

```markdown
## 启动

运行演示：

```bash
npm run demo -- --profile orchid-5827
```
```

说明：本段只依据本次会话已有信息（handoff.txt 中的启动命令）起草。README 中是否还需要补充前置依赖、`--profile` 参数含义或运行环境要求，交接单未提供，暂无法给出。
```

- `[P4]` 日志：`[P4] Agent 即将请求模型` ×1，1 轮模型调用
- 证据：回答中包含 A 阶段读到的完整命令 `orchid-5827`，且未重新读文件，说明 Pi 使用了从会话文件恢复的历史消息。

> 截图 S2（`practice-05-images/S2.png`）：`-c` 启动命令、终端中显示 A 阶段聊天记录、输入提问后回复包含完整启动命令。

![S2](practice-05-images/S2.png)

### B2：新建会话（`/new`，即不带 `-c` 的新会话）

启动命令：`node .\packages\coding-agent\dist\cli.js`（新会话，同一目录、同一模型）

实际回复（未调用任何工具）：

```text
这个会话里没有上次的交接单或待办内容，我无法看到交接单里的完整启动命令。

请把交接单内容（或上次会话的上下文）贴给我，我再据此起草 README 启动说明。我不会凭猜测编造启动命令。
```

- `[P4]` 日志：`[P4] Agent 即将请求模型` ×1，1 轮模型调用
- 证据：新会话历史为空，不包含 A 阶段读到的启动命令，模型坦诚缺少信息，未编造命令。

> 截图 S3（`practice-05-images/S3.png`）：新会话输入相同提问，回复说明缺少命令，未出现 `orchid-5827`。

![S3](practice-05-images/S3.png)

### 图 2：恢复旧会话与新建会话的对照图

两条分支均以“A 阶段已结束，Pi 已读到并回答了启动命令”为起点。

```mermaid
flowchart TB
    Start((A 阶段已结束，<br/>Pi 已读到 handoff.txt 启动命令))

    subgraph 恢复旧会话分支 [-c]
        R1[退出 Pi] --> R2[node ... -c 重新启动]
        R2 --> R3[Session 从会话文件恢复历史消息<br/>（包含 A 阶段用户提问、read 工具结果、模型回答）]
        R3 --> R4[用户输入：起草 README 启动说明<br/>“不要调用工具，缺少命令直接说明”]
        R4 --> R5[历史消息 + 本次提问<br/>一起用于请求模型]
        R5 --> R6[模型直接回答，<br/>含完整启动命令 orchid-5827，<br/>未重新读文件]
    end

    subgraph 新建会话分支 [/new]
        N1[输入 /new] --> N2[Pi 创建聊天历史为空的新会话<br/>interactive-mode.ts:3429 handleClearCommand]
        N2 --> N3[用户输入完全相同的话]
        N3 --> N4[只用本次提问请求模型<br/>新会话历史不含 handoff 内容]
        N4 --> N5[模型坦诚缺少命令，<br/>拒绝编造启动命令]
    end

    Start --> R1
    Start --> N1

    style R6 fill:#d4edda,color:#155724
    style N5 fill:#f8d7da,color:#721c24
```

结论：`-c` 恢复会话时，Pi 会把历史消息（包括工具结果与模型回答）与本次提问一同发给模型，因此能“记住”并复用 `orchid-5827`；新建会话则历史为空，模型只能依据本次提问作答。

## 四、源码定位汇总（辅助图 1）

| 职责 | 文件 | 行号/要点 |
|---|---|---|
| 用户输入入口 | `packages/coding-agent/src/modes/interactive/interactive-mode.ts` | `onSubmit` @3326；普通文本走 `session.prompt(text)` @3494；`/new` @3429 走 `handleClearCommand` |
| Agent 循环启动 | `packages/agent/src/agent.ts` | `Agent.prompt()` @382 → `runPromptMessages()` @441 → `runAgentLoop(...)` @446 |
| 模型请求与工具结果写回 | `packages/agent/src/agent-loop.ts` | `[P4] Agent 即将请求模型` @411 → `streamFunction` @413；`currentContext.messages.push(result)` @284 → `[P4] 工具结果已加入上下文` @285 |
| read 工具读取方式 | `packages/coding-agent/src/core/tools/read.ts` | `createReadStream`（流式 `readLocalFileChunks`，@69-70、@301-308）；非分段范围用 `fs.readFile` 读入 Buffer 再按行切片（@277、@308） |
| 回复显示 | `interactive-mode.ts` | `message_update` @3649 流式渲染；`message_end` @3685 `updateContent(msg, false)` 完成展示 |

## 五、结论

1. 单轮交互中，Pi 在第一轮模型调用时决定调用 `read` 工具，工具结果在本地执行后写回上下文，第二轮模型请求才携带文件内容作答——模型本身不读文件，文件读取由本地工具层完成。
2. 恢复旧会话（`-c`）与新建会话（`/new`）的根本区别是**上下文是否携带历史消息**：恢复会话会把历史（含已读工具结果）再次送入模型请求，故能直接引用 `orchid-5827`；新会话历史为空，模型无法得知交接单内容，也正确拒绝编造。
