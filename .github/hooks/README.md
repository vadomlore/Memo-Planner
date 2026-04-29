# Hook Notes

这个目录提供“自动采样 + 后续清洗”的基础链路。

## 方案结构

- `chat-log-archive.json.template`：workspace hook 模板，安装脚本会据此生成目标工作区的 hook 文件
- `scripts/archive-chat-event.ps1`：把原始事件摘要追加到 `%USERPROFILE%\\.memo-planner\\chat-log\\inbox\\YYYY-MM-DD.jsonl`
- `scripts/debug-chat-hook.ps1`：可选的调试脚本，用来确认 hook 是否被触发
- `daily-state.instructions.md`：在整理今天、复盘、周总结时，优先回收 inbox 中当天的有效信号
- `Chat Log Archiver` agent：把 `inbox` 中的原始事件整理成长期可读的 `interaction-profile.md`、`7d-state-rollup.md`、`daily/*.md`

## 为什么这样设计

只靠 instruction 不能保证每轮都写入。

hook 更稳定，适合做两件事：

1. 记录时间和基础上下文
2. 把原始事件先放进 inbox

而真正的整理分两步：

1. `daily-state.instructions.md` 在整理今天或复盘时，把 inbox 里的当天事件回收到工作日志
2. `Chat Log Archiver` agent 再把 inbox 清洗成正式归档和长期画像

## 使用方式

1. 保留 `scripts/archive-chat-event.ps1`
2. 如果要确认 hook 是否生效，可额外保留 `scripts/debug-chat-hook.ps1`
3. 用 `scripts/install-work-assistant.ps1` 生成目标工作区的 `.github/hooks/chat-log-archive.json`
4. 日常执行“整理一下今天”“帮我复盘今天”等工作流，让 inbox 事件先沉淀到当日日志
5. 有需要时运行 `Chat Log Archiver` agent，把 inbox 事件整理进正式归档

## 限制

- hook 能稳定记录“有事件发生”和时间戳，但不一定总能拿到完整语义摘要
- 归档质量仍然取决于后续 instruction 或 agent 的整理
- 如果当前 Copilot 版本对 workspace hooks 支持有限，可把这个目录当作将来启用的模板