# 实践课3：Pi Agent 源码安装与编译

- 姓名拼音：tangyu
- 学号：202430224095
- 日期：2026-12-03
- 个人作业仓库：https://github.com/wudanzhangsanfeng/practice
- 小组代码仓库：https://github.com/applerere/pi-hunnu-2026

## 实验环境与源码

| 项目 | 值 |
|---|---|
| 本地目录 | `D:\github_repositories\practice\practice-02\pi-hunnu-2026` |
| origin | `https://github.com/applerere/pi-hunnu-2026.git` |
| 当前分支 | `main` |
| 完整提交编号 | `c3cc91632d0a1950fb122605b190233f2aa0006e` |
| 构建后工作区状态 | 干净（`git status --short` 无输出，见任务六的说明） |

## 任务一：检查开发工具版本

在 PowerShell 中执行并记录：

```powershell
node --version
npm --version
git --version
```

| 工具 | 本机实际版本 |
|---|---|
| Node.js | `v24.14.0`（Node.js 24 LTS，满足根项目 `>=22.19.0` 要求） |
| npm | `11.9.0`（随 Node.js 安装，未单独安装） |
| Git | `2.53.0.windows.1` |

> 截图 S1（`images/S1.png`）：终端显示 `node --version`、`npm --version`、`git --version` 三条命令及实际输出。

![S1](images/S1.png)

## 任务二：下载课程仓库源码（第二次实践已完成）

本步骤在第二次实践课已完成，此处直接复用已有克隆。核对信息：

```powershell
Get-Location
git remote -v
git branch --show-current
git rev-parse HEAD
git status --short
```

输出：当前目录为 `D:\github_repositories\practice\practice-02\pi-hunnu-2026`；origin 指向小组组织仓库 `applerere/pi-hunnu-2026`；分支 `main`；提交编号 `c3cc91632d0a1950fb122605b190233f2aa0006e`。

> 截图 S2（`images/S2.png`）：终端显示上述核对命令与输出（可复用实践课2的 S1 截图，建议重新执行一遍以显示本次时间点）。

![S2](images/S2.png)

## 任务三：阅读配置，确认安装与编译的依据

### 1. Node.js 版本要求在哪里

在根目录 `package.json` 的 `engines` 字段：

```json
"engines": {
	"node": ">=22.19.0"
}
```

这是整个工作区的最低 Node.js 版本声明；本次使用 Node.js 24 LTS（v24.14.0）高于最低要求。根配置没有锁定具体的 npm 版本。

### 2. `npm run build` 实际从哪里读取命令

`npm run build` 读取根 `package.json` 的 `scripts.build`，内容是一条显式的 `cd packages/<模块> && npm run build` 命令链，按固定顺序依次进入 11 个子包：

```text
telemetry → schema → chord → tui → codemode → mcp → ai → durable → env → agent → coding-agent
```

每个子包构建时再读取各自 `package.json` 的 `scripts.build`。也就是说，"npm run build"的具体行为由项目配置决定，npm 本身不内置任何编译逻辑；`&&` 表示前一步成功才继续下一步。

> 截图 S3a（`images/S3a.png`）：根 `package.json` 中 `engines.node` 的定义。
> 截图 S3b（`images/S3b.png`）：根 `package.json` 中 `scripts.build` 的命令链。

![S3a](images/S3a.png)
![S3b](images/S3b.png)

## 任务四：安装项目依赖

确认当前目录包含根 `package.json` 后执行：

```powershell
npm install --ignore-scripts
```

本次实际输出（退出码 0）：

```text
added 335 packages in 33s

57 packages are looking for funding
```

该命令的作用：

- 根据 `package.json` 和 `package-lock.json` 解析、下载并安装依赖，锁文件一致时使用锁定版本；
- 在本地建立 `node_modules` 并按 workspaces 配置关联 `packages/` 下的本地包（符号链接）；
- 安装编译器（TypeScript）、打包工具（esbuild）等开发工具；
- `--ignore-scripts` 跳过 `postinstall`、`prepare` 等生命周期脚本，不影响之后主动执行的 `npm run build`。

本次安装中的警告（均不影响安装成功）：

- `npm warn Unknown project config "min-release-age" / "min-release-age-exclude"`：仓库的 npm 配置项比本机 npm 11.9.0 认识的更新，属于提示性警告；
- `npm warn deprecated node-domexception@1.0.0`、`npm warn deprecated prebuild-install@7.1.3`：依赖已弃用的提示，不等同于安装失败；
- 未出现 `EBADENGINE`：Node.js 24 满足所有依赖的版本要求。

> 截图 S4（`images/S4.png`）：显示 `npm install --ignore-scripts` 结束时的输出与退出码，能区分警告与错误。

![S4](images/S4.png)

## 任务五：本地编译与构建产物验证

### 1. 首次构建

在仓库根目录执行：

```powershell
npm run build
```

本次构建过程要点（总耗时约 3 分 29 秒，退出码 0）：

- `telemetry`、`schema`、`chord`、`tui`、`codemode`、`mcp` 依次用 `tsc -p tsconfig.build.json` 编译出 `dist/`；
- `ai` 先执行 `generate-models`（`catalog/generate.ts --strict`）联网刷新模型目录数据：从 models.dev、NVIDIA NIM、OpenRouter、Vercel AI Gateway、Radius 拉取目录，生成 1666 个支持工具的模型条目；随后 `build:offline` 校验数据、编译并拷贝数据到 `dist/providers`；
- `durable`、`env`、`agent` 依次编译；
- `coding-agent` 先 `build:unbundled`（tsc 产出 `dist/`、拷贝主题/图片/export-html 模板、给入口加可执行头），再用 esbuild 打包出 `dist/bundle/`，最终输出：

```text
Built packages\coding-agent\dist\bundle (84 files, 9.4 MiB)
```

### 2. 检查并运行构建产物

```powershell
Test-Path .\packages\coding-agent\dist\bundle\cli.js
node .\packages\coding-agent\dist\bundle\cli.js --version
```

本次实际结果：

| 检查项 | 结果 |
|---|---|
| `Test-Path` 入口文件 | `True` |
| `node dist/bundle/cli.js --version` | `1.5.2` |
| 上一条命令退出码（`$LASTEXITCODE`） | `0` |

版本号 `1.5.2` 与各子包 `package.json` 的版本一致，说明构建产物可运行。

> 截图 S5（`images/S5.png`）：显示构建结束的最后一段输出（`Built ... 84 files, 9.4 MiB`）、退出码 0、`Test-Path` 为 True、以及 `--version` 输出的版本号。

![S5](images/S5.png)


### 3. 后续重新构建

首次构建成功后，模型目录数据已生成且有效，之后可用 `npm run build:offline` 重新编译——它复用已有模型数据，跳过联网刷新；若提示数据缺失或过期，恢复网络后重新执行 `npm run build`。

## 任务六：启动本地源码版本并完成一次会话

### 1. 验证本地源码入口

```powershell
.\pi-test.bat --version
```

本次实际输出 `1.5.2`。`pi-test.bat` 调用 `pi-test.ps1`，由 Node.js 加载源码解析器直接运行 `packages/coding-agent/src/cli.ts`，即运行的是刚下载的源码而不是全局安装的 `pi`。

### 2. 启动交互界面并完成会话

```powershell
.\pi-test.bat
```

本地源码版与全局安装的 Pi 共用 `~/.pi/agent` 配置目录，第一次实践课已完成的登录凭据仍有效，因此无需重新 `/login`。在界面中发送如下提示词并确认收到模型回复：

```text
请用一句话说明源码和编译产物的区别。只回答问题，不修改文件。
```

### 3. 如何确保运行的是本地源码？两种入口的适用场景

- **确保方式**：不使用全局 `pi` 命令，而是通过 `.\pi-test.bat` 启动——它直接执行仓库内的 `src/cli.ts` 源码入口；再用 `node .\packages\coding-agent\dist\bundle\cli.js --version` 验证打包产物版本同为 `1.5.2`，两条路径互相印证。
- **源码入口（`src/cli.ts` / `pi-test.bat`）**：适合开发调试阶段，修改 `src` 后无需完整构建即可运行，便于断点与快速迭代。
- **`dist/bundle/cli.js` 入口**：适合验证打包产物，运行形态接近发布版本（chunk 拆分、懒加载），用于确认"用户实际拿到的程序"能正常工作。

> 截图 S6（`images/S6.png`）：显示 `.\pi-test.bat` 启动命令与终端上下文、Pi 界面、本人提示词及实际模型回复（可分多张；不包含 API Key、`auth.json` 或授权回调地址）。

![S6](images/S6.png)

## 遇到的困难与解决过程

1. **`npm warn Unknown project config "min-release-age"` 警告刷屏**
   现象：安装和每次子包构建前都出现两条未知配置警告。
   分析：仓库 `.npmrc` 使用了较新 npm 的配置项，本机 npm 11.9.0 尚未识别，属于前向兼容提示，不影响任何构建结果。
   处理：确认退出码均为 0 后保留现状，未改动仓库配置。

2. **依赖弃用警告（node-domexception、prebuild-install）**
   现象：`npm install` 输出两条 `deprecated` 警告。
   分析：上游依赖已停止维护，当前版本仍可用。
   处理：只记录不处理，没有执行 `npm audit fix --force`，避免擅自改变课程锁定的依赖版本。

3. **首次构建依赖网络**
   现象：`ai` 包的 `generate-models` 需要联网拉取模型目录数据，网络异常会导致整个 `npm run build` 失败。
   处理：确认网络可用后重新执行 `npm run build` 成功；之后改用 `npm run build:offline` 复用已有模型数据。构建产物出现 `Built packages\coding-agent\dist\bundle (84 files, 9.4 MiB)` 且退出码 0 才算成功，不能只看某一个子包通过。

4. **PowerShell 5.1 不支持 `&&` 串联命令**
   现象：手动串联多条命令（如"构建后再检查产物"）时 PowerShell 报语法错误。
   处理：分多条执行，或用分号 `;` 串联；用 `$LASTEXITCODE` 检查上一条命令的退出码。根构建脚本中的 `&&` 由 npm 调用的 cmd 解释，不受影响。

5. **`npm install` 改写了 `package-lock.json`**
   现象：安装后 `git status --short` 显示 ` M package-lock.json`（本机 npm 版本与仓库生成锁文件的 npm 版本不同所致）。
   处理：执行 `git checkout -- package-lock.json` 恢复锁文件，保持小组仓库工作区干净；不向小组仓库提交本地锁文件改动。

## 总结

本次完成了"源码在哪里、依赖装在哪里、构建执行了什么、正在运行哪个版本"的全链路验证：源码位于 `practice-02/pi-hunnu-2026`（提交 `c3cc916`），依赖由根目录 `npm install --ignore-scripts` 统一装入根 `node_modules`，`npm run build` 按根 `scripts.build` 顺序编译 11 个子包并由 esbuild 打出 `dist/bundle/`，产物与源码入口运行版本均为 `1.5.2`。
