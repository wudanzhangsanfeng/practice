# 实践课4：Pi Agent模型调用与运行流程 [tangyu] [202430224095]

## 仓库链接

- 个人作业仓库：https://github.com/wudanzhangsanfeng/practice
- 小组代码仓库：https://github.com/applerere/pi-hunnu-2026
- 个人实验报告：https://github.com/wudanzhangsanfeng/practice/blob/main/practice-04.md

## 完成情况

- [x] 任务一 给 Agent 循环加两行日志（`packages/agent/src/agent-loop.ts` 第 284、412 行处插入 `[P4]` 日志）

  ![S1](https://github.com/wudanzhangsanfeng/practice/raw/main/practice-04-images/S1.png)
  ![S2](https://github.com/wudanzhangsanfeng/practice/raw/main/practice-04-images/S2.png)

- [x] 任务二 重新编译并启动（`npm run build` 成功，`$LASTEXITCODE` 为 0；`node .\packages\coding-agent\dist\cli.js` 打开 Pi 交互界面）

  ![S3a](https://github.com/wudanzhangsanfeng/practice/raw/main/practice-04-images/S3a.png)
  ![S3b](https://github.com/wudanzhangsanfeng/practice/raw/main/practice-04-images/S3b.png)
  ![S4](https://github.com/wudanzhangsanfeng/practice/raw/main/practice-04-images/S4.png)

- [x] 任务三 对比两次运行

  会话 A（直接问答，1 轮模型调用、无工具）：

  ![S5](https://github.com/wudanzhangsanfeng/practice/raw/main/practice-04-images/S5.png)

  会话 B（读取文件，2 轮模型调用、1 次 read）：

  ![S6](https://github.com/wudanzhangsanfeng/practice/raw/main/practice-04-images/S6.png)

## 核心结论

- 会话 A：日志仅 `[P4] Agent 即将请求模型` ×1，未调用工具，1 轮模型调用即作答。
- 会话 B：日志依次为 `即将请求模型` → `工具结果已加入上下文` → `即将请求模型`，共 2 轮模型调用；实际读文件的是本地 `read` 工具，下一轮模型请求多带了这条工具结果（文件内容 `P4-TANGYU-20261203`）。
- 实验文件 `practice4.txt` 内容：`P4-TANGYU-20261203`。
