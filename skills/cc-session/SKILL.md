---
name: cc-session
description: Claude Code Session 管理。清空当前 session、列出历史 session、恢复指定 session。当用户说"清空session"、"列出session"、"恢复session"、"/clear"、"/resume"、"list sessions"时使用此 Skill。
---

# Claude Code Session 管理

通过 tmux 管理运行中的 Claude Code 实例的 session 生命周期。

## 前置条件

- `openclaw-repairman.service` 正在运行并使用 tmux 启动
- tmux session 名称: `openclaw-repairman`
- 脚本目录: 当前工作目录下的 `scripts/`

## 操作

### 清空当前 Session

向 Claude Code 发送 `/clear` 命令，清空当前对话上下文。

```bash
bash scripts/claude-session-clear.sh
```

**注意:** 执行后当前上下文会被清空，无法恢复。执行前请确认用户意图。

### 列出可用 Session

列出当前项目下所有历史 session，按修改时间倒序排列。

```bash
bash scripts/claude-session-resume.sh list
```

输出格式: `短ID  修改时间  大小  [名称]`

### 恢复指定 Session

通过 session ID（支持前 8 位短 ID）恢复到历史 session。

```bash
bash scripts/claude-session-resume.sh <session-id>
```

**注意:** 执行后上下文会切换到目标 session。

## Discord 触发词

| 操作 | 触发词 |
|------|--------|
| 清空 | "清空session"、"clear session"、"/clear"、"清空对话"、"重新开始" |
| 列出 | "列出session"、"list sessions"、"查看session"、"历史session" |
| 恢复 | "恢复 <id>"、"resume <id>"、"切换到 <id>" |

## 流程规范

1. **清空**: 先回复"正在清空..."，执行脚本，脚本执行后当前上下文即被清空
2. **列出**: 执行脚本，格式化结果返回，提示用户可发送短 ID 恢复
3. **恢复**: 先回复"正在恢复..."，执行脚本，脚本执行后上下文切换到目标 session
