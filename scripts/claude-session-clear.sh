#!/usr/bin/env bash
# Claude Code Session 清空脚本
# 通过 tmux send-keys 向 Claude Code 发送 /clear 命令
# 用法: ./claude-session-clear.sh
#
# 前置条件: openclaw-repairman.service 使用 tmux 启动

set -euo pipefail

TMUX_SESSION="openclaw-repairman"
SERVICE_NAME="openclaw-repairman"

# 检查 tmux session 是否存在
if ! tmux has-session -t "$TMUX_SESSION" 2>/dev/null; then
    echo "ERROR: tmux session '$TMUX_SESSION' 不存在"
    echo "请确认 $SERVICE_NAME.service 正在运行且使用 tmux 启动"
    exit 1
fi

echo "正在向 Claude Code 发送 /clear 命令..."

# 先捕获发送前的输出用于对比
BEFORE=$(tmux capture-pane -t "$TMUX_SESSION" -p -l 5 2>/dev/null || echo "")

# 发送 /clear
tmux send-keys -t "$TMUX_SESSION" "/clear" Enter

# 等待命令生效
sleep 4

# 捕获执行后的输出
AFTER=$(tmux capture-pane -t "$TMUX_SESSION" -p -l 10 2>/dev/null || echo "(无法捕获输出)")

echo "=== 执行结果 ==="
echo "$AFTER"
echo "================"
echo "✓ Session 清空命令已发送"
