# 路线图

> 每个阶段结束都要有能用的东西，可以随时停在任何一个阶段。

## P0 仓库卫生

只动各仓库本身，不改架构。

- [ ] feed-curator：pipes.json 自动导出在两台机器间反复冲突——**根因**：开发机与 mac-mini 的 feed-curator 都在跑，pipe_export 各自把本机 DB 的订阅源导出并 commit+push main（`app/services/pipe_export.py`），而两机 DB 配置已分叉（开发机 arXiv/具身清单，mac-mini 36氪清单）。开发机服务已临时停掉（`launchctl bootout gui/$UID ~/Library/LaunchAgents/com.feed-curator.plist`，重启用 `bootstrap`），本地 main 已同步 origin/main。待定：哪边配置为准 + 导出器是否只允许一台跑（走 OpenSpec change）
- [x] we-mp-rss：origin 改为 `zjjiang/we-mp-rss`（SSH），上游挂为 `upstream`；`driver/wx.py` 登录修复已提交（待推送）
- [x] deputy：`docs/openclaw-setup` 合回 main 并推送；origin 顺带从 HTTPS 改为 SSH（本机 443 直连不通）
- [x] credi-insights：antd 分支已由 PR #18 合入 main（另一会话操作），本地同步并删除分支
- [x] order-scout：`CLAUDE.md` 已提交并推送
- [ ] RSSHub 端口统一：开发机 1200 与 feed-curator 文档 9002 对齐

## P1 Workspace

- [x] `repos/` 软链接统一目录 + `bin/link-repos`
- [ ] `repos.yaml` + `bin/os status`（届时 link-repos 改为读 repos.yaml）
- [ ] `os up/down`、`os doctor`
- [ ] `infra/docker-compose.yml` 收编 RSSHub
- [ ] `docs/ports.md`、`docs/deploy.md`、`CLAUDE.md`

## P2 手机 app 链路验证（不写代码）

- [ ] mac-mini 装 Tailscale，开 Tailscale Serve
- [ ] 打开龙虾 `/v1/chat/completions`，配 token
- [ ] 手机用现成的 OpenAI 兼容客户端连上，和龙虾对话
- [ ] 确认 main session key，验证 app 与微信共享上下文

## P3 第一个助理（建议先做事业助理）

事业助理的数据最多（deputy、feed-curator、order-scout），学习价值大，隐私压力小。

- [ ] 用 pi 1.0 搭事业助理，接 deputy / feed-curator MCP
- [ ] 确定龙虾调用助理的方式（见待定问题 1）
- [ ] 接 Langfuse（自托管），建第一版评测集
- [ ] 接记忆（OpenViking），对比有无记忆的效果
- [ ] 给 order-scout 加只读 MCP

## P4 生活助理

- [ ] 接 steward / anchor（credi-insights 经 steward）
- [ ] 落实 anchor 的隐私边界：原文不出助理、trace 脱敏
- [ ] 公共状态：龙虾转述 vs 共享记忆，做对比实验

## P5 自己的手机 app

- [ ] 语音为主的交互：识别、合成、打断、免看屏幕
- [ ] 讲知识场景：素材来自 feed-curator 资讯和 deputy 学习模块
- [ ] 统一周复盘：OKR 进度 + 事业推进 + 生活打卡 + 心绪状态 + 收支

## 待定问题

1. **龙虾怎么调用助理？** 方案 A：每个助理包成 MCP server，暴露 `ask(task, context)`，龙虾当工具调用。方案 B：OpenClaw 原生的 subagents / ACP agents 机制。需要先读 mac-mini 上那个版本的文档再定。
2. **公共状态放哪里？** 龙虾每次转述，还是放进共享记忆空间。
3. **app 用哪个 session key**，能否与微信共享 main session。
4. **anchor 相关 trace 的处理**：完全不进 Langfuse，还是只记结构。
5. **助理代码放哪里？** 放 harbor 的 `agents/` 下，还是各自独立成仓库。
6. **MCP 库是否统一？** 判断层目前 deputy 用官方 mcp SDK，其余用 fastmcp。
7. **mac-mini 上 OpenClaw 的版本**：开发机装的是 2026.2.26，deputy 文档按 2026.10 写，线上以实际为准。
8. **OpenViking 是否适合**：先调研再接入，备选是 OpenClaw 自带的 memory-core / memory-lancedb。
