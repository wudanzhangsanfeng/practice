# 实践课3：Pi Agent源码安装与编译 [tangyu] [202430224095]

## 仓库链接

- 个人作业仓库：https://github.com/wudanzhangsanfeng/practice
- 小组代码仓库（本次编译的源码）：https://github.com/applerere/pi-hunnu-2026
- 个人实验报告：https://github.com/wudanzhangsanfeng/practice/blob/main/practice-03/practice-03-report.md

## 完成情况

- [x] 任务一 检查并准备 Node.js、npm 和 Git，记录实际版本（Node.js v24.14.0 / npm 11.9.0 / Git 2.53.0.windows.1）

  ![S1](https://github.com/wudanzhangsanfeng/practice/raw/main/practice-03/images/S1.png)

- [x] 任务二 下载课程仓库源码（第二次实践已完成，本次核对：分支 main，提交 c3cc916）

  ![S2](https://github.com/wudanzhangsanfeng/practice/raw/main/practice-03/images/S2.png)

- [x] 任务三 阅读配置，确认安装与编译依据（`engines.node >= 22.19.0`；`npm run build` 读取根 `scripts.build` 的 11 包顺序命令链）

  ![S3a](https://github.com/wudanzhangsanfeng/practice/raw/main/practice-03/images/S3a.png)
  ![S3b](https://github.com/wudanzhangsanfeng/practice/raw/main/practice-03/images/S3b.png)

- [x] 任务四 根目录安装依赖（`npm install --ignore-scripts`，added 335 packages，退出码 0）

  ![S4](https://github.com/wudanzhangsanfeng/practice/raw/main/practice-03/images/S4.png)

- [x] 任务五 本地编译并验证产物（`npm run build` 成功；`Test-Path dist/bundle/cli.js` 为 True；`--version` 输出 1.5.2，退出码 0）

  ![S5](https://github.com/wudanzhangsanfeng/practice/raw/main/practice-03/images/S5.png)

- [x] 任务六 启动本地源码版本并完成一次会话（`.\pi-test.bat` 运行 src 源码入口，收到模型回复）

  ![S6](https://github.com/wudanzhangsanfeng/practice/raw/main/practice-03/images/S6.png)

- [x] 记录遇到的困难与解决过程（npm 未知配置警告、依赖弃用警告、首次构建联网、PowerShell 5.1 不支持 `&&`、锁文件被改写，详见报告"遇到的困难与解决过程"一节）

## 说明

本次编译使用的源码为小组组织仓库 `applerere/pi-hunnu-2026` 的 `main` 分支（提交 `c3cc91632d0a1950fb122605b190233f2aa0006e`）。运行本地源码使用 `.\pi-test.bat`（直接执行 `packages/coding-agent/src/cli.ts`），并用 `node .\packages\coding-agent\dist\bundle\cli.js --version` 验证打包产物，两者版本一致为 `1.5.2`。
