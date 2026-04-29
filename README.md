# Memo Planner

`Memo Planner` 是一个围绕个人执行节奏设计的 Copilot 工作流包，核心不是堆更多任务，而是把每天真正重要的事情整理清楚、记录下来、再在结束时完成一次轻量复盘。

它的三个核心能力很简单：

- `daily work schedule`：生成当天真正能执行的工作安排
- `daily work record`：沉淀当天事实、任务进展和上下文
- `daily work review`：在收尾时输出复盘、卡点和下一步建议

在这三个核心之上，`Memo Planner` 再补充 ToDo 分解、状态判断、环境数据采集和聊天归档，让整套流程既能落地执行，也能长期积累。

## Why Memo Planner

很多工作流工具擅长收集任务，但不擅长帮你把一天过完。

`Memo Planner` 更关注三个更接近真实工作日的问题：

- 早上开始时，今天到底先做什么
- 白天推进时，任务和上下文怎样持续沉淀
- 晚上收尾时，今天做成了什么、卡在哪里、明天怎么接

它不是一个通用项目管理平台，而是一套更贴近日常个人执行的轻量工作流。你可以把它理解成一个围绕 `schedule -> record -> review` 运行的 Copilot companion。

## Quick Start

1. 下载这个目录，并把它作为独立仓库或工具目录保存。
2. 修改 `scripts/work-assistant-workspaces.example.json`，填入你自己的工作区路径。
3. 运行 `scripts/install-work-assistant.ps1`，把 `.github` 资产、模板和工具同步到目标工作区。
4. 打开目标工作区，在 Copilot Chat 里直接输入：`给我生成今天的工作安排`。

如果你还希望补充环境信号，再初始化 `tools/daily-life-environment-data-collection/`，生成当天的环境数据。

## 包含功能

- Daily work schedule：把当天事项整理成上午、下午、收尾三个可执行时间段
- Daily work record：把日志、待办、上下文和环境信息沉淀到统一记录里
- Daily work review：沉淀完成情况、卡点、状态变化和次日建议
- ToDo 分解：把模糊任务拆成更小的行动步骤，降低启动门槛
- 状态判断与低负担调度：根据精力、情绪、专注度给出更保守的安排
- 周总结：汇总最近 7 天的工作推进和状态趋势
- 环境数据采集：定时采集天气、湿度、空气质量、工作地点和热点事件，写入本地 `data/daily_log.json`
- 聊天归档：把 Copilot Chat 的事件先采样到 inbox，再二次清洗为长期归档
- 多工作区复用：用安装脚本把同一套 hook、instruction、skill、agent 分发到多个仓库

## 目录结构

- `.github/instructions/`：工作整理和聊天归档的规则
- `.github/skills/track/`：日常整理工作流 skill
- `.github/agents/`：聊天归档 agent
- `.github/prompts/`：周总结 prompt
- `.github/hooks/`：workspace hook 说明和模板
- `.github/templates/`：近 7 天状态模板
- `templates/`：工作日志模板和可复制的状态模板
- `scripts/`：采样脚本、调试脚本、批量安装脚本
- `tools/daily-life-environment-data-collection/`：每日环境信息采集工具

## 适合怎么发布

现在这套内容已经可以单独推送到 GitHub 使用。建议直接以当前目录作为仓库根目录发布，仓库名可用 `memo-planner`。下载者只需要：

1. 把这个目录放进任意位置
2. 根据需要调整 `scripts/work-assistant-workspaces.example.json`
3. 运行 `scripts/install-work-assistant.ps1`
4. 重启目标工作区或重新打开聊天会话

## 安装脚本会做什么

`install-work-assistant.ps1` 会把以下内容同步到目标工作区：

- `.github/instructions/daily-state.instructions.md`
- `.github/instructions/chat-archive.instructions.md`
- `.github/skills/track/SKILL.md`
- `.github/agents/chat-log-archiver.agent.md`
- `.github/prompts/weekly-review.prompt.md`
- `.github/hooks/chat-log-archive.json`
- `.github/hooks/README.md`
- `.github/templates/state-memory-template.md`
- `scripts/archive-chat-event.ps1`
- 可选的 `scripts/debug-chat-hook.ps1`
- `tools/daily-life-environment-data-collection/` 下的源码、配置、脚本和依赖文件

## 可以直接怎么用

聊天里常用这些命令：

- `整理一下今天`
- `给我生成今天的工作安排`
- `把今天的 todo 拆一下`
- `按我现在状态重排今天`
- `生成低负担版计划`
- `帮我复盘今天`
- `周总结`
- `把这次对话里的长期特征更新到 chat_log`

本地环境数据采集常用这些命令：

```powershell
cd .\tools\daily-life-environment-data-collection
py -3 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
scripts\run_agent.bat --slot morning
```

如果需要自动采集，再以管理员 PowerShell 运行：

```powershell
cd .\tools\daily-life-environment-data-collection
.\scripts\register_tasks.ps1
```

## 默认依赖

- VS Code + GitHub Copilot Chat
- 目标环境支持 workspace `.github` 资产
- Windows PowerShell 5.1 或更高版本
- 聊天归档默认写入 `%USERPROFILE%\\.memo-planner\\chat-log`

环境数据采集部分额外依赖：

- Python 3
- `requests`
- Windows 计划任务（如果要定时采集）

如果下载者希望把聊天归档放到别的位置，可以直接在 `scripts/work-assistant-workspaces.example.json` 里修改 `archiveRootDir`，再执行安装。