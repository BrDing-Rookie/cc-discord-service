# Claude Code Discord Service

将 Claude Code 作为 Discord Bot 持久运行的运维工具集。通过 Discord 消息与 Claude Code 交互，适用于服务器远程运维、团队协作等场景。

## 核心能力

**服务化运行** — 基于 systemd + tmux 将 Claude Code 以后台服务形式运行，开机自启、故障自动重启，通过 Discord Channel 插件接收和响应消息。

**Session 管理** — 清空当前对话、列出历史 session、恢复指定 session，支持通过 Discord 消息触发。

**一键部署** — 交互式配置向导，从环境检查、Discord Bot 创建引导、插件安装到 systemd 服务部署全流程自动化。

## 项目结构

```
scripts/                           # 运维脚本
├── openclaw-repairman.service     # systemd 服务单元示例
├── claude-tmux-launcher.sh        # tmux 启动器（供 systemd 调用）
├── claude-session-clear.sh        # 清空当前 session
└── claude-session-resume.sh       # 列出/恢复历史 session

skills/                            # Claude Code Skills
├── cc-session/                    # Session 管理 skill
└── cc-discord-setup/              # Discord 配置部署 skill
    ├── scripts/setup-discord-service.sh
    └── templates/                 # 参数化的 service 和 launcher 模板
```

## 快速开始

1. 克隆项目到目标服务器
2. 运行配置向导：`bash skills/cc-discord-setup/scripts/setup-discord-service.sh`
3. 按提示提供 Discord Bot Token 等信息
4. 服务启动后在 Discord 中完成配对

## 前置条件

- Claude Code CLI v2.1.80+
- Bun 运行时
- tmux
- Discord Bot（需开启 Message Content Intent）
