# 实践课1：Pi Agent 安装与使用

- 姓名拼音：[填写]
- 学号：[填写]
- 日期：2026-11-26
- 个人作业仓库：https://github.com/wudanzhangsanfeng/prictice

## 环境信息

| 项目 | 版本 / 说明 |
|---|---|
| 操作系统 | Windows 10.0.26200 |
| Node.js | v24.14.0 |
| npm | 11.9.0 |
| Git | 2.53.0.windows.1 |
| Pi | 1.6.1（安装于 `C:\Users\Lenovo\.pi\agent\bin\pi.cmd`） |

## 任务一 本地安装并启动

安装命令（官方 README / pi.dev）：

```powershell
powershell -c "irm https://pi.dev/install.ps1 | iex"
```

安装器输出（节选）：

```text
Pi Installer
Pi will install to C:\Users\Lenovo\.pi\agent\bin\pi.cmd
Downloading managed installer release metadata
Installing managed Pi dependencies
added 122 packages in 30s
Verifying managed Pi 1.6.1
Activating managed Pi 1.6.1
Managed Pi install complete
Pi was installed successfully.
Added C:\Users\Lenovo\.pi\agent\bin to your user PATH.
```

启动验证：

```powershell
cd D:\github_repositories\practice\pi-test
pi
```

`pi --version` 输出 `1.6.1`；首次启动出现 "No models available" 提示，说明客户端已启动、尚未配置模型。

> 截图 S1（`images/S1.png`）：Pi 启动画面，含版本信息与当前工作目录 `pi-test`。

![S1](images/S1.png)

## 任务二 配置模型并完成一次会话

方式：API Key（`/login` → Sign in with an API key）。

1. 在 DeepSeek API 平台创建 API key；
2. Pi 内 `/login`，选择 API Key 方式，搜索并选择 DeepSeek，粘贴密钥（密钥不截图、不入库）；
3. 以同样方式配置第二个提供商（视觉模型，如 Google Gemini）；
4. 发送 `你好`，收到模型回复。

> 截图 S2（`images/S2.png`）：自己发出的提示词、模型实际回复、当前模型信息（不含密钥）。

![S2](images/S2.png)

## 任务三 切换模型与思考级别

- 切换前模型：[如 deepseek/deepseek-chat]，思考级别：[如 off]
- `/model`（或 Ctrl+L）切换为：[如 deepseek/deepseek-reasoner]
- 发送「请用一句话解释持续集成」，确认会话正常
- `/thinking`（或 Shift+Tab）将思考级别从 [off] 切换为 [high]

> 截图 S3（`images/S3a.png`、`images/S3b.png`）：切换前后的模型名称与思考级别状态。

![S3a](images/S3a.png)
![S3b](images/S3b.png)

选择理由：思考级别是模型的推理设置，并非更换模型。简单问答用 off/low 可减少等待时间和 token 用量；涉及多步推理、代码分析的任务用 high/xhigh 更稳妥。较高思考级别不保证答案更好，按任务复杂度权衡。

## 任务四 引用代码并粘贴小图片

### A 使用 @ 引用代码文件

`pi-test\hello.py`：

```python
def add(a, b):
    return a + b

print(add(2, 3))
```

在 `pi-test` 目录启动 Pi，输入 `@` 并在候选列表中选中 `hello.py`，发送：

> 请解释 @hello.py 的功能，说明运行后输出什么。只解释，不修改文件。

模型回复解释了 `add` 函数并给出输出 `5`。

> 截图 S4（`images/S4.png`）：引用的文件名、问题与实际回复。

![S4](images/S4.png)

### B 粘贴小图片并测试

使用画图生成 200×200 图片（蓝色方块 + 数字 7），截取内容到剪贴板（非复制文件路径），切换到支持图片输入的模型，在输入区按 Alt+V 粘贴，发送：

> 请描述图片中的颜色、形状和数字。

> 截图 S5（`images/S5.png`）：已附加图片的提示、问题与实际回复。

![S5](images/S5.png)

原始小图（`pi-test\seven.png`）：

![seven](images/seven.png)

## 任务五 安装并使用一个插件

- 插件名称：`pi-web-access`（npm v0.48.0，作者 Nico Bailon，仓库 https://github.com/nicobailon/pi-web-access）
- 作用：网页搜索、URL 抓取、PDF 提取、YouTube 视频理解等网页访问能力
- 所需配置：基础 URL 抓取无需额外配置（部分搜索后端可选配各自的 key）

安装命令（个人级）：

```powershell
pi install npm:pi-web-access
```

安装输出（`pi-test\install-web-access.log`）：

```text
Installing npm:pi-web-access...

added 211 packages in 8s
Installed npm:pi-web-access
```

`pi list` 核对：

```text
User packages:
  npm:pi-web-access
    C:\Users\Lenovo\.pi\agent\npm\node_modules\pi-web-access
```

完全退出 Pi 后重新运行 `pi`，启动画面 `[Extensions]` 区域出现 `pi-web-access`。随后试用最小功能：

> 请获取 https://example.com 的页面标题

观察对应工具调用及结果（返回 "Example Domain"）。

> 截图 S6（`images/S6.png`）：安装成功输出、重启后 `[Extensions]` 加载信息、一次插件功能调用结果。

![S6](images/S6.png)

## 任务六 让 AI 安装一个 PPT Skill（选做）

在项目目录 `D:\github_repositories\practice\ppt-demo` 启动 Pi，发送：

> 请从 https://github.com/anthropics/skills 下载 skills/pptx 完整目录，安装到当前项目的 .pi/skills/pptx。保留 SKILL.md、LICENSE.txt 和 scripts 等支持文件，记录源 commit。只安装这个 Skill，不修改其他项目，不自动安装依赖；如目标已存在先说明情况。完成后列出目录结构。

重启 Pi 后 Ctrl+O 检查 `[Skills]` 中的 `pptx`，并调用：

```text
/skill:pptx 请说明这个 Skill 的名称、用途和所在目录
```

> 截图 S7（`images/S7.png`）：Skill 目录结构（含 SKILL.md、LICENSE.txt、scripts）。
> 截图 S8（`images/S8.png`）：重启后发现 `pptx` 且 `/skill:pptx` 调用成功。

![S7](images/S7.png)
![S8](images/S8.png)

## 附录：本地文件清单

```text
D:\github_repositories\practice\
├─ practice-01\
│  ├─ practice-01-report.md      # 本报告
│  ├─ practice-01-issue.md       # Issue 草案
│  └─ images\                    # 截图（S1-S6，选做 S7/S8、seven.png）
├─ ppt-demo\
│  └─ .pi\skills\pptx\           # 任务六（选做）安装的 PPT Skill
└─ pi-test\
   ├─ hello.py                   # 任务四 A
   ├─ seven.png                  # 任务四 B 原始小图
   ├─ make-image.ps1             # 生成小图并复制到剪贴板
   └─ install-web-access.log     # 任务五安装输出
```

注意事项：未提交 `auth.json`（`C:\Users\Lenovo\.pi\agent\auth.json`）、完整 API Key 或授权回调链接。
