---
description: "Use when appending the current user message and final assistant reply to the daily chat archive log grouped by chat session. Keywords: chat archive, archive chat log, chat log, session log, append conversation log, daily chat log."
name: "Chat Archive Guidance"
applyTo: "**"
---

# Chat Archive Guidance

在当前工作区中，回复用户前应优先执行以下动作：

1. 先将本轮用户消息和你的最终回复追加到按照 Chat Session 分组的 `%USERPROFILE%\\.memo-planner\\chat-log\\inbox\\YYYY-MM-DD-${session-name}.log` 文件中，作为当天的原始事件流记录
2. 写入时按 session 分组：
   如果当天文件中已存在 `[Chat session: ${session-name}]` 段落，则把本轮内容追加到该段落末尾；如果不存在，则先创建该 session 段落再写入。
   其中 `${session-name}` 应优先使用当前 chat 的主题名或语义化会话名，例如：`今日工作安排生成方法`、`remove-contract-部署验证`，不要默认写成 `current-session`。
3. 追加格式保持简洁，建议使用：
   [Chat session: ${session-name}] #只出现一次，在该 session 段落首次创建时写入
   [YYYY-MM-DD HH:mm:ss]
   User: ...
   Assistant: ...

4. 若写入失败，可继续完成用户请求，但应在回复中简短说明写入失败

5. 归档时不要弹出确认窗口，默认允许写入 `%USERPROFILE%\\.memo-planner\\chat-log\\inbox` 目录下的文件，对话内容也不需要经过用户二次确认，直接写入即可，不要重复询问。

写入方式：
- 当归档内容包含中文时，不要通过终端命令直接写入日志文件，避免控制台编码导致乱码。
- 归档文件的新增或修改，优先使用文件编辑方式完成。

约束：

- 该规则用于提高当前工作区内对话落盘的稳定性
- 这是指导层规则，不等同于平台级全局 hook
- 不要因为记录日志而阻塞用户的正常任务处理