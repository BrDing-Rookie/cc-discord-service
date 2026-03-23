#!/usr/bin/env bash
# Claude Code tmux 启动器
# 供 systemd service 调用，在 tmux 中启动 Claude Code 并保持前台运行
# systemd 通过此脚本管理 Claude Code 生命周期

set -euo pipefail

TMUX_SESSION="openclaw-repairman"
LOG_FILE="/home/ubuntu/openclaw-maintenance/openclaw-repairman.log"
WORK_DIR="/home/ubuntu/openclaw-maintenance"

# 清理可能残留的同名 tmux session
tmux kill-session -t "$TMUX_SESSION" 2>/dev/null || true

# 截断日志文件（避免无限增长）
: > "$LOG_FILE"

# 在 tmux 中启动 Claude Code
tmux new-session -d -s "$TMUX_SESSION" -c "$WORK_DIR" \
    "/usr/bin/claude --dangerously-skip-permissions --channels plugin:discord@claude-plugins-official 2>&1"

# 配置 pipe-pane 将输出同步写入日志
tmux pipe-pane -t "$TMUX_SESSION" -o "cat >> ${LOG_FILE}"

echo "Claude Code 已在 tmux session '$TMUX_SESSION' 中启动"
echo "日志输出: $LOG_FILE"

# 保持前台运行，等待 tmux session 结束
# 这样 systemd 能正确跟踪进程生命周期
while tmux has-session -t "$TMUX_SESSION" 2>/dev/null; do
    sleep 5
done

echo "tmux session '$TMUX_SESSION' 已结束"
exit 0
