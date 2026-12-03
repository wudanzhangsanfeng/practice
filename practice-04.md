# 实践课4：Pi Agent 的模型调用与运行流程

- 姓名拼音：tangyu
- 学号：202430224095
- 日期：2026-12-03
- 个人作业仓库：https://github.com/wudanzhangsanfeng/practice
- 小组代码仓库：https://github.com/applerere/pi-hunnu-2026

## 一、源码修改

修改文件：`packages/agent/src/agent-loop.ts`（本次版本的插入位置与教师演示的行号一致：第 284、412 行）。

### 1. 模型调用前打印日志（原第 412 行上方）

```diff
 	const resolvedApiKey =
 		(config.getApiKey ? await config.getApiKey(config.model.provider) : undefined) || config.apiKey;
 
+	console.error("[P4] Agent 即将请求模型");
 	const response = await streamFunction(config.model, llmContext, {
 		...config,
 		apiKey: resolvedApiKey,
```

> 截图 S1（`practice-04-images/S1.png`）：编辑器中 agent-loop.ts 的文件名、行号，新增的 `[P4] Agent 即将请求模型` 日志，以及其下方紧邻的 `await streamFunction(...)`。

![S1](practice-04-images/S1.png)

### 2. 工具结果加入上下文后打印日志（原第 284 行下方）

```diff
 				for (const result of toolResults) {
 					currentContext.messages.push(result);
+					console.error("[P4] 工具结果已加入上下文");
 					newMessages.push(result);
 				}
```

> 截图 S2（`practice-04-images/S2.png`）：agent-loop.ts 中的 for 循环、`currentContext.messages.push(result)` 和紧接着新增的 `[P4] 工具结果已加入上下文` 日志。

![S2](practice-04-images/S2.png)

两处日志都写到 `console.error`（stderr），不会污染模型输出；日志在 `for` 循环内，每写入一条工具结果就打印一次。

## 二、重新编译与启动

保存源码后在仓库根目录执行 `npm run build`。构建过程重新生成了模型目录（1666 个支持工具的模型），11 个子包全部编译成功，最后输出 `Built packages\coding-agent\dist\bundle (84 files, 9.4 MiB)`，`$LASTEXITCODE` 为 `0`。

> 截图 S3a/S3b（`practice-04-images/S3a.png`、`S3b.png`）：根目录执行 `npm run build` 的命令与构建结束返回提示符的部分、以及 `$LASTEXITCODE` 输出 `0`。

![S3a](practice-04-images/S3a.png)
![S3b](practice-04-images/S3b.png)

随后用本次编译产物启动：

```powershell
node .\packages\coding-agent\dist\cli.js
```

> 截图 S4（`practice-04-images/S4.png`）：`node .\packages\coding-agent\dist\cli.js` 命令与成功打开的 Pi 交互界面。

![S4](practice-04-images/S4.png)

实验文件 `practice4.txt`（仓库根目录，内容一行）：

```text
P4-TANGYU-20261203
```

## 三、两次会话的实际记录

两个会话均使用同一模型、各自新开会话（不带历史），日志按终端中出现的先后顺序抄录。

### 会话 A：直接问答

输入指令：

```text
请直接用一句话解释什么是 Git 分支。
```

实际观察到的 `[P4]` 日志：

```text
[P4] Agent 即将请求模型
```

Pi 的最终回复：

```text
Git 分支是一条独立的开发线，让你在不影响主线代码的情况下并行开发、试验或修复，之后再合并回去。
```

记录：**没有调用任何工具**（无"工具结果已加入上下文"日志），只出现 **1 条**"即将请求模型"日志，即进入了 **1 轮**模型调用，拿到回答后本轮结束。

> 截图 S5（`practice-04-images/S5.png`）：会话 A 的输入指令、Pi 最终回复和实际出现的 `[P4]` 日志（1 条"即将请求模型"、无工具日志）。

![S5](practice-04-images/S5.png)

### 会话 B：读取文件

输入指令：

```text
请用 read 工具读取当前目录的 practice4.txt，并告诉我文件中的实验代号。
```

实际观察到的 `[P4]` 日志（按出现顺序）：

```text
[P4] Agent 即将请求模型
[P4] 工具结果已加入上下文
[P4] Agent 即将请求模型
```

Pi 的最终回复：

```text
文件中的实验代号是：`P4-TANGYU-20261203`
```

记录：**调用了 1 次 `read` 工具**（读取 `practice4.txt`），两类日志交替出现，共进入 **2 轮**模型调用——第 1 轮模型决定调用工具；工具执行完、结果写入上下文后，第 2 轮模型基于工具结果作答。

> 截图 S6（`practice-04-images/S6.png`）：会话 B 的输入指令、`read` 工具读取 practice4.txt 的记录、Pi 返回的实验代号，以及按顺序出现的两条"即将请求模型"与一条"工具结果已加入上下文"日志（一屏放不下可拆为 S6a/S6b 并在报告中按顺序抄录）。

![S6](practice-04-images/S6.png)

## 四、运行流程对比与说明

| 对比项 | 会话 A：直接问答 | 会话 B：读取文件 |
|---|---|---|
| 输入指令 | 一句话解释 Git 分支 | 用 read 读取 practice4.txt 并报告代号 |
| 是否调用工具 | 否 | 是，1 次 `read` |
| "即将请求模型"日志条数 | 1 | 2 |
| "工具结果已加入上下文"日志条数 | 0 | 1 |
| 模型调用轮数 | 1 轮 | 2 轮 |
| 最终回复依据 | 模型自身知识 | 第 2 轮请求中携带的工具结果（文件内容） |

### 谁实际读了文件？

不是模型本身。模型只是在自己的输出里**发起了一次 `read` 工具调用**；真正读文件的是**本地工具层**——`agent` 的循环在拿到工具调用后通过 `executeToolCalls` 执行内置 `read` 工具，读取当前目录的 `practice4.txt`。

### 下一轮模型请求多带了什么？

`for` 循环里的 `currentContext.messages.push(result)` 把 `read` 工具的执行结果作为一条 **tool 结果消息**追加进上下文。因此第 2 轮 `streamFunction` 请求比第 1 轮多带的就是这条工具结果（文件内容 `P4-TANGYU-20261203`），模型据此回答。这也解释了会话 B 的日志顺序：`即将请求模型` →（模型发起工具调用）→ `工具结果已加入上下文` →（携带结果再次请求）→ `即将请求模型`。

### 运行链路简图

```mermaid
flowchart LR
  subgraph 本地
    CA["coding-agent<br/>CLI/TUI、会话与内置工具装配"]
    AG["agent<br/>agent-loop 循环"]
    AI["ai<br/>provider 适配、流式事件"]
    TL["工具层（read 等）"]
  end
  M["远程模型服务<br/>（HTTPS，流式返回）"]

  CA -->|"提交用户消息"| AG
  AG -->|"streamFunction(model, 上下文)"| AI
  AI -->|"请求 + 流式增量"| M
  M -->|"文本 / 工具调用增量"| AI
  AI -->|"text / toolcall 事件"| AG
  AG -->|"执行工具调用"| TL
  TL -->|"工具结果写回上下文"| AG
```

- `coding-agent` 负责交互界面与会话管理，把用户消息交给 `agent`；
- `agent` 的 `agent-loop` 在每轮把当前上下文经 `streamFunction` 交给 `ai`（即两行 `[P4]` 日志夹住的循环骨架）；
- `ai` 把上下文转换成对应提供商的请求格式，通过 HTTPS 调用远程模型服务并解析流式事件；
- 模型返回工具调用时，`agent` 执行本地工具并把结果写回上下文，再进入下一轮。

## 五、遇到的困难与解决

1. **日志与交互界面混在一起**：`console.error` 输出到 stderr，会和 TUI 画面交错。处理：按出现顺序记录日志，必要时结合会话导出核对；两行日志本身就是实验对象，混排不影响判断顺序。
2. **PowerShell 把 stderr 显示为红色错误块**（`NativeCommandError`）：这是 PowerShell 对 stderr 的默认呈现，并非命令失败。处理：以 `$LASTEXITCODE` 判断成败（两次会话均为 0）。
3. **确认运行的是新编译产物**：修改后必须重新 `npm run build`，且用 `node .\packages\coding-agent\dist\cli.js` 启动编译产物，而不是 `pi-test.bat`（后者直接运行 `src` 源码，虽同样能看到日志，但本实验要求验证"加日志 → 重新编译 → 运行产物"的完整链路）。

## 六、结论

两行日志精确标出了 agent 循环的两个关键位置：模型请求入口（每轮一次）和工具结果写回（每条一次）。会话 A 只经历 1 次模型请求；会话 B 经历了"请求 → 工具结果写回 → 再请求"的完整后半段循环，证明 Pi 的模型调用是**按轮进行**的，工具执行发生在本地、结果以消息形式进入下一轮上下文。
