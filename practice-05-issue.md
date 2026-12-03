# 实践课5：Pi Agent工具调用与会话恢复 [tangyu] [202430224095]

## 仓库链接

- 个人作业仓库：https://github.com/wudanzhangsanfeng/practice
- 小组代码仓库：https://github.com/applerere/pi-hunnu-2026
- 个人实验报告：https://github.com/wudanzhangsanfeng/practice/blob/main/practice-05.md

## 完成情况

- [x] 任务 A 创建 handoff.txt（两行：待办 + 启动命令 `npm run demo -- --profile orchid-5827`），单轮 read 工具读取，2 轮模型调用，日志为 `即将请求模型` → `工具结果已加入上下文` → `即将请求模型`

  ![S1](https://github.com/wudanzhangsanfeng/practice/raw/main/practice-05-images/S1.png)

- [x] 图 1：单轮工具调用代码级时序图（五条生命线，标注 onSubmit/Agent.prompt/runAgentLoop/streamFunction/read 工具/message_update/end 等真实位置）

- [x] 任务 B `-c` 恢复旧会话：未调用工具，直接写出完整命令 `orchid-5827`（证据：使用恢复的会话历史）

  ![S2](https://github.com/wudanzhangsanfeng/practice/raw/main/practice-05-images/S2.png)

- [x] 新建会话：同一句话，模型坦诚缺少命令，拒绝编造，未调用工具

  ![S3](https://github.com/wudanzhangsanfeng/practice/raw/main/practice-05-images/S3.png)

- [x] 图 2：恢复旧会话 vs 新建会话对照流程图

- [x] 源码定位：onSubmit (interactive-mode.ts:3326)、Agent.prompt (agent.ts:382)、runAgentLoop (agent.ts:446)、streamFunction (agent-loop.ts:413)、read 工具流式/整体读取 (read.ts:69-70,301-308)、message_update/end (interactive-mode.ts:3649/3685)

## 说明

实验在小组仓库 `applerere/pi-hunnu-2026` main 分支提交 `c3cc91632d0a1950fb122605b190233f2aa0006e` 的本地编译产物（版本 1.5.2）上进行。随机标识为 `orchid-5827`（替代作业示例的 `river-731`）。
