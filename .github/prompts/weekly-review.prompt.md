---
name: "周总结"
description: "Use when: 周总结、周复盘、分析最近一周状态趋势、汇总 work-log 和 chat_log"
argument-hint: "可选：补充本周重点或时间范围"
agent: "agent"
---

请基于最近 7 天的工作记录和聊天归档生成周总结。

优先读取以下内容：

- `work-log/` 下最近 7 天的日志
- `%USERPROFILE%\\.memo-planner\\chat-log\\7d-state-rollup.md`
- `%USERPROFILE%\\.memo-planner\\chat-log\\interaction-profile.md`
- `%USERPROFILE%\\.memo-planner\\chat-log\\daily/` 下最近 7 天的记录
- `tools/daily-life-environment-data-collection/data/` 下最近 7 天的环境数据

输出要求：

1. 给出本周任务推进概览
2. 总结本周精力、情绪、专注度趋势
3. 识别高频诱因，例如任务过载、切换过多、通勤、家庭安排、休息不足
4. 提炼本周有效的工作模式和无效模式
5. 给出下周建议，优先低负担、可执行、可持续
6. 如果能看出恢复需求，明确提出恢复建议，例如散步、去公园、减少任务密度

风格要求：

- 简洁
- 结构化
- 低压力
- 不做没有证据支撑的判断

如果信息不足，请明确写出不确定性。