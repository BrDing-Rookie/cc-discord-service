#!/usr/bin/env bash
# Claude Code Discord Channel 一键部署脚本
# 支持交互式和参数传入两种模式
#
# 交互式:
#   bash setup-discord-service.sh
#
# 参数模式:
#   bash setup-discord-service.sh \
#     --token "BOT_TOKEN" \
#     --service-name "claude-discord" \
#     --work-dir "/home/user/project" \
#     --user "ubuntu" \
#     --skip-permissions

set -euo pipefail

# ========== 颜色定义 ==========
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

info()  { echo -e "${BLUE}[INFO]${NC} $*"; }
ok()    { echo -e "${GREEN}[OK]${NC} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
err()   { echo -e "${RED}[ERROR]${NC} $*" >&2; }

# ========== 脚本路径 ==========
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATE_DIR="$(cd "$SCRIPT_DIR/../templates" && pwd)"

# ========== 默认值 ==========
DISCORD_TOKEN=""
SERVICE_NAME="claude-discord"
WORK_DIR="$(pwd)"
RUN_USER="$(whoami)"
SKIP_PERMISSIONS=""
SERVICE_DESC="Claude Code Discord Channel"
CLAUDE_BIN=""
BUN_PATH=""

# ========== 参数解析 ==========
while [[ $# -gt 0 ]]; do
    case "$1" in
        --token)
            DISCORD_TOKEN="$2"; shift 2 ;;
        --service-name)
            SERVICE_NAME="$2"; shift 2 ;;
        --work-dir)
            WORK_DIR="$2"; shift 2 ;;
        --user)
            RUN_USER="$2"; shift 2 ;;
        --description)
            SERVICE_DESC="$2"; shift 2 ;;
        --skip-permissions)
            SKIP_PERMISSIONS="--dangerously-skip-permissions"; shift ;;
        --help|-h)
            echo "用法: $0 [选项]"
            echo ""
            echo "选项:"
            echo "  --token TOKEN           Discord Bot Token"
            echo "  --service-name NAME     服务名称 (默认: claude-discord)"
            echo "  --work-dir DIR          工作目录 (默认: 当前目录)"
            echo "  --user USER             运行用户 (默认: 当前用户)"
            echo "  --description DESC      服务描述 (默认: Claude Code Discord Channel)"
            echo "  --skip-permissions      添加 --dangerously-skip-permissions 标志"
            echo "  -h, --help              显示帮助"
            exit 0
            ;;
        *)
            err "未知参数: $1"
            exit 1
            ;;
    esac
done

# ========== 环境检查 ==========
check_environment() {
    info "检查环境依赖..."
    local has_error=0

    # 检查 claude
    if command -v claude &>/dev/null; then
        CLAUDE_BIN="$(command -v claude)"
        local claude_ver
        claude_ver="$(claude --version 2>/dev/null || echo 'unknown')"
        ok "Claude Code: $claude_ver ($CLAUDE_BIN)"
    else
        err "未找到 claude 命令。请先安装 Claude Code CLI。"
        echo "  安装: npm install -g @anthropic-ai/claude-code"
        has_error=1
    fi

    # 检查 bun
    if command -v bun &>/dev/null; then
        BUN_PATH="$(dirname "$(command -v bun)")"
        ok "Bun: $(bun --version) ($BUN_PATH)"
    else
        err "未找到 bun 命令。Discord 插件需要 Bun 运行时。"
        echo "  安装: curl -fsSL https://bun.sh/install | bash"
        has_error=1
    fi

    # 检查 tmux
    if command -v tmux &>/dev/null; then
        ok "tmux: $(tmux -V)"
    else
        err "未找到 tmux 命令。"
        echo "  安装: sudo apt install tmux  # Debian/Ubuntu"
        has_error=1
    fi

    if [[ $has_error -eq 1 ]]; then
        err "环境检查未通过，请先安装缺失的依赖。"
        exit 1
    fi

    echo ""
}

# ========== Discord 插件检查 ==========
check_discord_plugin() {
    info "检查 Discord 插件..."
    if claude plugin list 2>/dev/null | grep -q "discord"; then
        ok "Discord 插件已安装"
    else
        warn "Discord 插件未安装，正在安装..."
        claude plugin install @claude-plugins-official/discord
        ok "Discord 插件安装完成"
    fi
    echo ""
}

# ========== 交互式收集参数 ==========
collect_params_interactive() {
    echo ""
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}  Claude Code Discord Channel 配置向导${NC}"
    echo -e "${BLUE}========================================${NC}"
    echo ""

    # Discord Bot Token
    if [[ -z "$DISCORD_TOKEN" ]]; then
        echo -e "${YELLOW}如果还没有 Discord Bot，请先完成以下步骤:${NC}"
        echo "  1. 访问 https://discord.com/developers/applications"
        echo "  2. 点击 'New Application' 创建应用"
        echo "  3. 进入 'Bot' 页面，点击 'Reset Token' 获取 Token"
        echo "  4. 开启 'Message Content Intent' (Privileged Gateway Intents)"
        echo "  5. 在 OAuth2 → URL Generator 中选择 'bot' scope"
        echo "     勾选权限: View Channels, Send Messages, Read Message History,"
        echo "     Send Messages in Threads, Attach Files, Add Reactions"
        echo "  6. 使用生成的 URL 邀请 Bot 到你的 Discord 服务器"
        echo ""
        read -rp "请输入 Discord Bot Token: " DISCORD_TOKEN
        if [[ -z "$DISCORD_TOKEN" ]]; then
            err "Bot Token 不能为空"
            exit 1
        fi
    fi

    # 服务名称
    read -rp "服务名称 [${SERVICE_NAME}]: " input
    SERVICE_NAME="${input:-$SERVICE_NAME}"

    # 工作目录
    read -rp "工作目录 [${WORK_DIR}]: " input
    WORK_DIR="${input:-$WORK_DIR}"

    # 运行用户
    read -rp "运行用户 [${RUN_USER}]: " input
    RUN_USER="${input:-$RUN_USER}"

    # 服务描述
    read -rp "服务描述 [${SERVICE_DESC}]: " input
    SERVICE_DESC="${input:-$SERVICE_DESC}"

    # 跳过权限
    if [[ -z "$SKIP_PERMISSIONS" ]]; then
        read -rp "是否添加 --dangerously-skip-permissions? (y/N): " input
        if [[ "${input,,}" == "y" || "${input,,}" == "yes" ]]; then
            SKIP_PERMISSIONS="--dangerously-skip-permissions"
            warn "已启用 --dangerously-skip-permissions，请确保你了解安全风险。"
        fi
    fi

    echo ""
}

# ========== 配置 Discord Token ==========
configure_token() {
    info "配置 Discord Bot Token..."

    local discord_env_dir="$HOME/.claude/channels/discord"
    mkdir -p "$discord_env_dir"

    local env_file="$discord_env_dir/.env"
    if [[ -f "$env_file" ]]; then
        warn "已存在 $env_file，将备份为 .env.bak"
        cp "$env_file" "${env_file}.bak"
    fi

    echo "DISCORD_BOT_TOKEN=${DISCORD_TOKEN}" > "$env_file"
    chmod 600 "$env_file"
    ok "Token 已写入 $env_file (权限: 600)"
    echo ""
}

# ========== 渲染模板 ==========
render_template() {
    local template_file="$1"
    local output_file="$2"

    local home_dir
    home_dir="$(eval echo "~${RUN_USER}")"

    local log_file="${WORK_DIR}/${SERVICE_NAME}.log"
    local launcher_path="${WORK_DIR}/scripts/${SERVICE_NAME}-launcher.sh"

    sed \
        -e "s|{{SERVICE_DESCRIPTION}}|${SERVICE_DESC}|g" \
        -e "s|{{USER}}|${RUN_USER}|g" \
        -e "s|{{WORK_DIR}}|${WORK_DIR}|g" \
        -e "s|{{HOME_DIR}}|${home_dir}|g" \
        -e "s|{{LAUNCHER_PATH}}|${launcher_path}|g" \
        -e "s|{{TMUX_SESSION}}|${SERVICE_NAME}|g" \
        -e "s|{{BUN_PATH}}|${BUN_PATH}|g" \
        -e "s|{{LOG_FILE}}|${log_file}|g" \
        -e "s|{{CLAUDE_BIN}}|${CLAUDE_BIN}|g" \
        -e "s|{{EXTRA_FLAGS}}|${SKIP_PERMISSIONS}|g" \
        "$template_file" > "$output_file"
}

# ========== 生成文件 ==========
generate_files() {
    info "生成服务文件..."

    local launcher_path="${WORK_DIR}/scripts/${SERVICE_NAME}-launcher.sh"
    local service_path="/tmp/${SERVICE_NAME}.service"

    # 确保 scripts 目录存在
    mkdir -p "${WORK_DIR}/scripts"

    # 渲染 launcher 脚本
    render_template "$TEMPLATE_DIR/claude-tmux-launcher.sh.template" "$launcher_path"
    chmod +x "$launcher_path"
    ok "Launcher 脚本: $launcher_path"

    # 渲染 service 文件
    render_template "$TEMPLATE_DIR/claude-discord.service.template" "$service_path"
    ok "Service 文件: $service_path"

    echo ""
    info "生成的 service 文件内容:"
    echo "---"
    cat "$service_path"
    echo "---"
    echo ""

    info "生成的 launcher 脚本内容:"
    echo "---"
    cat "$launcher_path"
    echo "---"
    echo ""
}

# ========== 安装服务 ==========
install_service() {
    local service_path="/tmp/${SERVICE_NAME}.service"
    local target_path="/etc/systemd/system/${SERVICE_NAME}.service"

    info "安装 systemd 服务..."
    echo "  将执行: sudo cp $service_path $target_path"
    echo "  将执行: sudo systemctl daemon-reload"
    echo "  将执行: sudo systemctl enable ${SERVICE_NAME}"
    echo ""

    read -rp "确认安装? (y/N): " confirm
    if [[ "${confirm,,}" != "y" && "${confirm,,}" != "yes" ]]; then
        warn "已取消安装。service 文件保留在: $service_path"
        return 1
    fi

    sudo cp "$service_path" "$target_path"
    sudo systemctl daemon-reload
    sudo systemctl enable "${SERVICE_NAME}"
    ok "服务已安装并设为开机自启"
    echo ""

    read -rp "是否立即启动服务? (y/N): " start_now
    if [[ "${start_now,,}" == "y" || "${start_now,,}" == "yes" ]]; then
        sudo systemctl start "${SERVICE_NAME}"
        sleep 2
        sudo systemctl status "${SERVICE_NAME}" --no-pager || true
    fi
    echo ""
}

# ========== 输出后续步骤 ==========
print_next_steps() {
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}  部署完成！后续步骤:${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo "1. 确认服务运行:"
    echo "   sudo systemctl status ${SERVICE_NAME}"
    echo ""
    echo "2. 查看日志:"
    echo "   journalctl -u ${SERVICE_NAME} -f"
    echo "   或查看: ${WORK_DIR}/${SERVICE_NAME}.log"
    echo ""
    echo "3. 连接 tmux 终端:"
    echo "   tmux attach -t ${SERVICE_NAME}"
    echo ""
    echo "4. Discord 配对:"
    echo "   a. 在 Discord 中向你的 Bot 发送任意消息"
    echo "   b. Bot 会回复一个 6 位配对码"
    echo "   c. 在 Claude Code 终端中执行: /discord:access pair <配对码>"
    echo ""
    echo "5. 管理命令:"
    echo "   sudo systemctl restart ${SERVICE_NAME}  # 重启"
    echo "   sudo systemctl stop ${SERVICE_NAME}     # 停止"
    echo "   sudo systemctl disable ${SERVICE_NAME}  # 取消自启"
    echo ""
}

# ========== 主流程 ==========
main() {
    check_environment
    collect_params_interactive
    check_discord_plugin
    configure_token
    generate_files
    install_service
    print_next_steps
}

main
