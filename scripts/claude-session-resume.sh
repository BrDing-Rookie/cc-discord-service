#!/usr/bin/env bash
# Claude Code Session 恢复脚本
# 用法:
#   ./claude-session-resume.sh list          # 列出可用 session
#   ./claude-session-resume.sh <session-id>  # 恢复指定 session
#
# 前置条件: openclaw-repairman.service 使用 tmux 启动

set -euo pipefail

TMUX_SESSION="openclaw-repairman"
SERVICE_NAME="openclaw-repairman"
PROJECT_SESSIONS_DIR="${HOME}/.claude/projects/-home-ubuntu-openclaw-maintenance"

usage() {
    echo "用法:"
    echo "  $0 list              列出可用的 session"
    echo "  $0 <session-id>      恢复指定 session（可以只输入前 8 位）"
    exit 1
}

list_sessions() {
    echo "=== 可用的 Claude Code Sessions ==="
    echo ""

    if [[ ! -d "$PROJECT_SESSIONS_DIR" ]]; then
        echo "(未找到 session 目录: $PROJECT_SESSIONS_DIR)"
        return
    fi

    # 按修改时间倒序排列
    local count=0
    while IFS= read -r f; do
        [[ -f "$f" ]] || continue
        local basename
        basename=$(basename "$f" .jsonl)
        local mtime
        mtime=$(stat -c '%y' "$f" 2>/dev/null | cut -d. -f1)
        local size
        size=$(du -h "$f" 2>/dev/null | cut -f1)

        # 尝试提取 session 名称（从 jsonl 第一行）
        local name=""
        local first_line
        first_line=$(head -1 "$f" 2>/dev/null || echo "")
        if command -v jq &>/dev/null && [[ -n "$first_line" ]]; then
            name=$(echo "$first_line" | jq -r '.sessionName // empty' 2>/dev/null || echo "")
        fi

        local short_id="${basename:0:8}"
        if [[ -n "$name" ]]; then
            printf "%-10s  %-20s  %6s  %s\n" "$short_id" "$mtime" "$size" "$name"
        else
            printf "%-10s  %-20s  %6s\n" "$short_id" "$mtime" "$size"
        fi
        count=$((count + 1))
    done < <(ls -t "$PROJECT_SESSIONS_DIR"/*.jsonl 2>/dev/null)

    echo ""
    echo "共 $count 个 session"
    echo "用法: $0 <short-id> 来恢复指定 session（输入前 8 位即可）"
}

resume_session() {
    local session_id="$1"

    # 支持短 ID 匹配
    local matched
    matched=$(find "$PROJECT_SESSIONS_DIR" -maxdepth 1 -name "${session_id}*.jsonl" -type f 2>/dev/null | head -1)

    if [[ -z "$matched" ]]; then
        echo "ERROR: 未找到匹配的 session: $session_id"
        echo "请用 '$0 list' 查看可用 session"
        exit 1
    fi

    local full_id
    full_id=$(basename "$matched" .jsonl)

    # 检查 tmux session
    if ! tmux has-session -t "$TMUX_SESSION" 2>/dev/null; then
        echo "ERROR: tmux session '$TMUX_SESSION' 不存在"
        echo "请确认 $SERVICE_NAME.service 正在运行且使用 tmux 启动"
        exit 1
    fi

    echo "正在恢复 session: $full_id ..."
    tmux send-keys -t "$TMUX_SESSION" "/resume $full_id" Enter

    # 等待命令生效
    sleep 4

    # 捕获输出确认
    local output
    output=$(tmux capture-pane -t "$TMUX_SESSION" -p -l 10 2>/dev/null || echo "(无法捕获输出)")

    echo "=== 执行结果 ==="
    echo "$output"
    echo "================"
    echo "✓ Session 恢复命令已发送: $full_id"
}

# 主逻辑
if [[ $# -lt 1 ]]; then
    usage
fi

case "$1" in
    list)
        list_sessions
        ;;
    -h|--help)
        usage
        ;;
    *)
        resume_session "$1"
        ;;
esac
