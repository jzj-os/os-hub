# Personal OS 运维规范

> 约束对象：人，以及任何在这两台机器上执行操作的 AI（开发机的 Claude Code、mac-mini 的运维窗口 AI）。
> 状态标注：✅ 已核实 / ❓ 待在 mac-mini 上确认。发现文档与实际不符时，改文档并在这里留记录。

## 1. 机器与角色

| 机器 | 角色 | 说明 |
|---|---|---|
| 开发机（MacBook，`~/Projects`） | 日常开发、实验 | 服务按需起停，可以随时停；不做生产 |
| mac-mini（家里） | 生产 | 龙虾（OpenClaw）+ 各服务常驻，通过微信对话消费；有一个运维窗口供 AI 执行命令 |

数据口径：**mac-mini 为准**（订阅源配置、生产数据）。开发机的 DB 只服务开发。

## 2. 端口与服务总表

### 开发机 ✅

| 服务 | 端口 | 运行方式 | 状态与备注 |
|---|---|---|---|
| MySQL（feed-curator / we-mp-rss / credi-insights 用） | 3306 | brew services | 常开 |
| Postgres 15（order-scout 用） | 5432 | brew services | 常开 |
| RSSHub | 1200 | harbor `infra/docker-compose.yml`（容器名 rsshub，只绑 127.0.0.1） | 注意：feed-curator 部分文档写 9002，以实际 1200 为准 |
| Chrome 调试浏览器 | 9222 | 手动启动 | order-scout 采集搭它的 CDP |
| feed-curator | 9003 | launchd `com.feed-curator.plist` | 2026-12-05 起停止，恢复见 §5 |
| OpenClaw 网关 | 18789（默认） | launchd `ai.openclaw.gateway.plist` | 开发机也装了一份，用于开发调试 ❓端口待核实 |
| deputy 看板 | 8899 | 手动 uvicorn | 按需 |
| steward 看板 | 8901 | 手动 uvicorn | 按需 |
| compass 看板 | 8902 | 手动 uvicorn | 按需 |
| anchor 看板 | 8903 | 手动 uvicorn | 按需 |
| order-scout web | 3100 | node（apps/server） | 按需 |
| credi-insights | 3000 | pm2（ecosystem.config.js）❓ | 按需 |

### mac-mini ❓（待运维 AI 首次盘点后回填）

上面每一项在 mac-mini 的实际端口、运行方式（launchd / pm2 / docker / 手动）、`.env` 位置，都需要在 mac-mini 上核实后填进来。已知差异：feed-curator 文档里 RSSHub 写的是 `:9002`。

## 3. 通用守则（所有 AI 操作者必读）

1. **改代码前先读目标仓库的 CLAUDE.md**。规矩是仓库级而非全局的。
2. **网络**：本机直连 GitHub 443 不通（有 Clash Verge 代理但 git 不走）。**git 一律用 SSH 远端**（`git@github.com:...`）；克隆上游可走 gh-proxy。8 个仓库现均为 SSH（steward 于 2026-12-07 切换）。
3. **数据不出家门**：所有 DB 数据、`.env`、API key 只在本机。禁止把 DB 文件、key、anchor 相关内容提交进 git 或发给外部服务。
4. **先看再动**：对服务做 stop/restart、对 DB 做写操作、对仓库做 reset 之前，先确认当前状态（进程、分支、未提交改动），并把要做的操作说清楚。
5. **改动留痕**：任何排障动作和结论记到 §8 故障档案，不重复踩坑。

## 4. Git 规矩

| 仓库 | 规矩 |
|---|---|
| **deputy** | ❌ 禁止直接 push main（main 是两处部署的同步源）。功能分支 + PR，用户本人合并。不 force push、不 reset --hard main |
| **feed-curator** | ❌ 禁止直接 push main。开发走 OpenSpec change（`openspec new change` → proposal → specs → design → tasks → 实现 → 测试）。分支 + PR，用户本人合并 |
| compass / steward / anchor / credi-insights / order-scout / we-mp-rss / harbor | 常规：小步提交，约定式 commit message（`feat:` / `fix:` / `docs:` / `chore:`…）。直接推 main 目前允许 ❓各仓库 CLAUDE.md 若另有规矩以其为准 |

通用：推送被拒（non-fast-forward）时先 `git fetch` 看远端多了什么，弄清楚再 rebase / merge，**禁止 force push**。

## 5. 本机服务 runbook（开发机）

统一入口（推荐，清单见 `repos.yaml`）：

```bash
cd ~/Projects/harbor
bin/os list        # 服务与基础设施清单 + 运行状态
bin/os status      # 所有子仓库 git 状态（分支/领先落后/未提交）
bin/os doctor      # 环境体检：远端协议、基础设施、launchd、端口
bin/os up <name>   # 启动（uvicorn/node 后台跑，日志落 /tmp/os-<name>.log；launchd/compose 内建处理）
bin/os down <name> # 停止
```

等价的手动方式：

```bash
# feed-curator（launchd）
launchctl bootstrap gui/$UID ~/Library/LaunchAgents/com.feed-curator.plist   # 启动
launchctl bootout   gui/$UID ~/Library/LaunchAgents/com.feed-curator.plist   # 停止
curl -s http://127.0.0.1:9003/health          # 健康检查 → {"status":"ok"}

# 手动起看板（判断/记录层，同构）
cd ~/Projects/<repo> && uv run uvicorn app.api:app --host 127.0.0.1 --port <端口>

# RSSHub（harbor/infra compose 管理，2026-12-07 起不再是裸 docker run）
docker compose -f ~/Projects/harbor/infra/docker-compose.yml up -d    # 启动（容器名 rsshub，只绑 127.0.0.1）
docker compose -f ~/Projects/harbor/infra/docker-compose.yml down     # 停止

# MySQL / Postgres
brew services list | grep -E 'mysql|postgres'

# order-scout：先确保 Postgres 起着 + Chrome 调试浏览器开着（9222）
```

feed-curator 注意：启动前 `set -a && source .env && set +a`（CLAUDE.md 有完整命令）；开发机**不配置** `PIPES_EXPORT_GIT`（导出门禁默认关，见 §7）。

## 6. mac-mini runbook（给运维窗口的 AI）

1. **盘点优先**：首次接管先按 §2「mac-mini」小节盘点各服务的实际端口、运行方式、`.env` 位置，回填文档并 commit 到 harbor（仅 harbor 可直接推 main）。
2. **部署流程**（手动，无 CI/CD）：`git fetch` → 确认 main 上有要部署的提交 → 各仓库按自己的方式重启（待盘点后细化）。
3. **feed-curator 生产机**：`.env` 必须有 `PIPES_EXPORT_GIT=1`（合并 PR #28 后加）。如果没有，每日自动导出会静默跳过（run_log kind='export' 的 error 字段会注明），docs/pipes.json 停止更新——这不是故障，是门禁。
4. **龙虾**：配置在 `~/.openclaw/openclaw.json`。MCP 子命令与 `mcp.servers` 格式按 OpenClaw 2026.10+ 版本（参考 deputy/docs/openclaw-setup.md）。改配置后 `openclaw mcp doctor <name> --probe` 验证。
5. **禁止事项**：不在 mac-mini 上做开发实验；不直接改 DB 数据（除非有明确指令并先备份）；不动 anchor 的 DB 原文。

## 7. 环境变量登记（跨机器有语义的）

| 变量 | 仓库 | 语义 | 开发机 | mac-mini |
|---|---|---|---|---|
| `PIPES_EXPORT_GIT` | feed-curator | `1`/`true` 才允许导出器 commit+push docs/pipes.json | 不配置（关闭） | `=1` ✅ 已生效（每日 02:08 自动导出） |
| `STEWARD_CREDI_DIR` / `STEWARD_CREDI_CMD` | steward | credi-insights MCP 子进程的路径与命令 | 默认 `~/Projects/credi-insights` | ❓路径是否一致 |
| `CURATOR_BASE_URL` | deputy | feed-curator 地址，默认 `127.0.0.1:9003` | 默认 | ❓ |

各仓库其余 env（DB URL、API key）见各自 `.env.example`，不入本表。

## 8. 故障档案

| 日期 | 现象 | 根因 | 处置 | 教训 |
|---|---|---|---|---|
| 2026-12-05 | feed-curator 反复出现 pipes.json 冲突、detached HEAD、卡死的 rebase | 开发机与 mac-mini 的 pipe_export 都在自动 commit+push，两机 DB 配置分叉互相打架 | 开发机服务停止；PR #28 加 `PIPES_EXPORT_GIT` 门禁（默认关，生产显式开）；配置口径定为 mac-mini 准 | 多机自动写同一文件必须有单写方门禁 |
| 2026-12-05 | deputy `git push` 报 443 连不上 | 远端是 HTTPS，本机直连 GitHub 443 不通 | 远端改 SSH（`git remote set-url`） | 本机 git 一律 SSH；steward 待切换 |
| 2026-12-05 | we-mp-rss push 被拒 | fork main 跟着上游同步了 54 个提交，本地落后 | fetch 后把本地修改变基到 origin/main 再推 | fork 型仓库先 fetch 看远端，别急着推 |
