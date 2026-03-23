---
name: cc-discord-setup
description: Claude Code Discord Channel 配置助手。检查前置条件、引导配置 Discord Bot、部署 systemd 自启动服务。当用户说"配置discord"、"setup discord"、"连接discord"、"discord配置"、"部署discord服务"时使用此 Skill。
---

# Claude Code Discord Channel 配置助手

交互式引导用户完成 Claude Code 连接 Discord channel 的全流程配置，并将服务设为 systemd 自启动。

## 前置条件（由本 Skill 自动检查）

| 依赖 | 最低版本 | 用途 | 安装方式 |
|------|---------|------|---------|
| Claude Code CLI | v2.1.80+ | 核心运行时 | `npm install -g @anthropic-ai/claude-code` |
| Bun | 任意版本 | Discord 插件运行时 | `curl -fsSL https://bun.sh/install \| bash` |
| tmux | 任意版本 | 会话管理 | `sudo apt install tmux` |
| Discord Bot | — | 消息通道 | [Discord Developer Portal](https://discord.com/developers/applications) |

### Discord Bot 创建步骤

1. 访问 [Discord Developer Portal](https://discord.com/developers/applications) → New Application
2. 进入 **Bot** 页面 → Reset Token → **保存 Token**（仅显示一次）
3. 开启 **Privileged Gateway Intents** → **Message Content Intent**
4. 进入 **OAuth2 → URL Generator**：
   - Scope: 选择 `bot`
   - Permissions: View Channels, Send Messages, Send Messages in Threads, Read Message History, Attach Files, Add Reactions
5. 使用生成的 URL 邀请 Bot 到你的 Discord 服务器

## 配置流程

### Phase 1: 环境检查

自动检测并报告环境状态：

```bash
# 检查 Claude Code 版本
claude --version

# 检查 Bun
bun --version

# 检查 tmux
tmux -V

# 检查 Discord 插件
claude plugin list 2>/dev/null | grep discord
```

**输出示例:**
```
[OK] Claude Code: 2.1.85 (/usr/bin/claude)
[OK] Bun: 1.2.5 (/home/user/.bun/bin)
[OK] tmux: tmux 3.4
[WARN] Discord 插件未安装
```

缺失项给出安装指引，全部通过后进入下一步。

### Phase 2: 收集必要信息

通过 AskUserQuestion 收集：

1. **Discord Bot Token** — 附上创建指引（见上方）
2. **服务名称** — tmux session 名、service 文件名、日志文件名（默认: `claude-discord`）
3. **工作目录** — Claude Code 的工作目录（默认: 当前目录）
4. **运行用户** — systemd 服务运行用户（默认: 当前用户）
5. **权限模式** — 是否使用 `--dangerously-skip-permissions`（默认: 否）

### Phase 3: 安装插件 & 配置 Token

```bash
# 安装 Discord 插件（如未安装）
claude plugin install @claude-plugins-official/discord

# 写入 Token（权限 600）
mkdir -p ~/.claude/channels/discord
echo "DISCORD_BOT_TOKEN=<token>" > ~/.claude/channels/discord/.env
chmod 600 ~/.claude/channels/discord/.env
```

### Phase 4: 生成并部署 systemd 服务

使用部署脚本或手动执行：

```bash
# 一键部署（交互式）
bash skills/cc-discord-setup/scripts/setup-discord-service.sh

# 或指定参数
bash skills/cc-discord-setup/scripts/setup-discord-service.sh \
  --token "BOT_TOKEN" \
  --service-name "claude-discord" \
  --work-dir "/home/user/project" \
  --user "ubuntu" \
  --skip-permissions
```

部署脚本会：
1. 从模板渲染 systemd service 文件和 tmux launcher 脚本
2. 安装到 `/etc/systemd/system/`
3. 执行 `systemctl daemon-reload && enable`
4. 可选立即启动并验证状态

**模板文件位置:**
- `templates/claude-discord.service.template` — systemd unit 模板
- `templates/claude-tmux-launcher.sh.template` — tmux launcher 模板

### Phase 5: 配对验证

1. 确认服务运行: `sudo systemctl status <service-name>`
2. 在 Discord 中向 Bot 发送任意消息
3. Bot 回复 6 位配对码
4. 在 Claude Code 终端（`tmux attach -t <service-name>`）中执行:
   ```
   /discord:access pair <配对码>
   ```
5. 配对成功后，切换到 allowlist 模式:
   ```
   /discord:access mode allowlist
   ```

## 服务管理命令

```bash
sudo systemctl status <service-name>     # 查看状态
sudo systemctl restart <service-name>    # 重启
sudo systemctl stop <service-name>       # 停止
sudo systemctl disable <service-name>    # 取消自启
journalctl -u <service-name> -f          # 查看日志
tmux attach -t <service-name>            # 连接终端
```

## 安全注意事项

- Bot Token 存储在 `~/.claude/channels/discord/.env`，权限 600，不要提交到 git
- 完成配对后务必切换到 allowlist 模式，防止未授权访问
- `--dangerously-skip-permissions` 会跳过所有权限检查，仅在可信环境使用
- 定期轮换 Bot Token

## 触发词

| 触发词 | 语言 |
|--------|------|
| "配置discord"、"连接discord"、"discord配置" | 中文 |
| "setup discord"、"configure discord" | 英文 |
| "部署discord服务"、"discord自启动" | 中文 |
