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
| MySQL（src-feeds / src-we-mp-rss / src-bills 用） | 3306 | brew services | 常开 |
| Postgres 15（src-gigs 用） | 5432 | brew services | 常开 |
| RSSHub | 1200 | harbor `infra/docker-compose.yml`（容器名 rsshub，只绑 127.0.0.1） | 注意：src-feeds 部分文档写 9002，以实际 1200 为准 |
| Chrome 调试浏览器 | 9222 | 手动启动 | src-gigs 采集搭它的 CDP |
| src-feeds | 9003 | launchd `com.feed-curator.plist` | 运行中（程序名仍是 feed-curator） |
| OpenClaw 网关 | 18789（默认） | launchd `ai.openclaw.gateway.plist` | 开发机也装了一份，用于开发调试 ❓端口待核实 |
| me-todo 看板 | 8899 | 手动 uvicorn | 按需 |
| me-life 看板 | 8901 | 手动 uvicorn | 按需 |
| me-goals 看板 | 8902 | 手动 uvicorn | 按需 |
| me-mind 看板 | 8903 | 手动 uvicorn | 按需 |
| src-gigs web | 3100 | node（apps/server） | 按需 |
| src-bills | 3000 | pm2（ecosystem.config.js）❓ | 按需 |

### mac-mini ❓（待运维 AI 首次盘点后回填）

上面每一项在 mac-mini 的实际端口、运行方式（launchd / pm2 / docker / 手动）、`.env` 位置，都需要在 mac-mini 上核实后填进来。已知差异：src-feeds 文档里 RSSHub 写的是 `:9002`。

## 3. 通用守则（所有 AI 操作者必读）

1. **改代码前先读目标仓库的 CLAUDE.md**。规矩是仓库级而非全局的。
2. **网络**：本机直连 GitHub 443 不通（有 Clash Verge 代理但 git 不走）。**git 一律用 SSH 远端**（`git@github.com:jzj-os/...`）；克隆上游可走 gh-proxy。9 个仓库均为 SSH，且已在组织 `jzj-os` 下。
3. **数据不出家门**：所有 DB 数据、`.env`、API key 只在本机。禁止把 DB 文件、key、me-mind 相关内容提交进 git 或发给外部服务。
4. **先看再动**：对服务做 stop/restart、对 DB 做写操作、对仓库做 reset 之前，先确认当前状态（进程、分支、未提交改动），并把要做的操作说清楚。
5. **改动留痕**：任何排障动作和结论记到 §8 故障档案，不重复踩坑。

## 4. Git 规矩

**2026-12-12 起全局收紧：所有仓库（含 os-hub）一律分支 + PR，禁止直接 push main。** PR 由用户本人合并。

| 仓库 | 规矩 |
|---|---|
| **me-todo**（原 deputy） | ❌ 禁止直接 push main（main 是两处部署的同步源）。功能分支 + PR，用户本人合并。不 force push、不 reset --hard main |
| **src-feeds**（原 feed-curator） | ❌ 禁止直接 push main。开发走 OpenSpec change（`openspec new change` → proposal → specs → design → tasks → 实现 → 测试）。分支 + PR，用户本人合并 |
| **os-hub** | ❌ 禁止直接 push main（2026-12-12 起，原「可直接推 main」取消）。分支 + PR |
| me-goals / me-life / me-mind / src-bills / src-gigs / src-we-mp-rss / agent-crew | 分支 + PR；me-goals / me-life 另有「push 先问」约定，各仓库 CLAUDE.md 细则以仓库为准。约定式 commit message（`feat:` / `fix:` / `docs:` / `chore:`…） |

通用：推送被拒（non-fast-forward）时先 `git fetch` 看远端多了什么，弄清楚再 rebase / merge，**禁止 force push**。

## 5. 本机服务 runbook（开发机）

统一入口（推荐，清单见 `repos.yaml`）：

```bash
cd ~/Projects/jzj-os/os-hub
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

# RSSHub（os-hub/infra compose 管理，2026-12-07 起不再是裸 docker run）
docker compose -f ~/Projects/jzj-os/os-hub/infra/docker-compose.yml up -d    # 启动（容器名 rsshub，只绑 127.0.0.1）
docker compose -f ~/Projects/jzj-os/os-hub/infra/docker-compose.yml down     # 停止

# MySQL / Postgres
brew services list | grep -E 'mysql|postgres'

# src-gigs：先确保 Postgres 起着 + Chrome 调试浏览器开着（9222）
```

src-feeds 注意：启动前 `set -a && source .env && set +a`（CLAUDE.md 有完整命令）；开发机**不配置** `PIPES_EXPORT_GIT`（导出门禁默认关，见 §7）。

## 6. mac-mini runbook（给运维窗口的 AI）

1. **盘点优先**：首次接管先按 §2「mac-mini」小节盘点各服务的实际端口、运行方式、`.env` 位置，回填文档并 commit 到 os-hub（仅 os-hub 可直接推 main）。
2. **部署流程**（2026-12-12 起改为 docker-compose 一键化）：全部应用容器化于 `deploy/docker-compose.yml`，一键脚本 `deploy/bootstrap.sh`（拉代码 → build → up）。**完整操作手册见 [deploy-mac-mini.md](deploy-mac-mini.md)**，含首次盘点、.env 填写、数据衔接、切换顺序、验证清单、龙虾 MCP 配置改动（stdio → HTTP）。切换前旧 launchd/pm2 方式照旧跑。
3. **src-feeds 生产机**：`.env` 必须有 `PIPES_EXPORT_GIT=1`（合并 PR #28 后加）。如果没有，每日自动导出会静默跳过（run_log kind='export' 的 error 字段会注明），docs/pipes.json 停止更新——这不是故障，是门禁。
4. **龙虾**：配置在 `~/.openclaw/openclaw.json`。MCP 子命令与 `mcp.servers` 格式按 OpenClaw 2026.10+ 版本（参考 me-todo/docs/openclaw-setup.md）。改配置后 `openclaw mcp doctor <name> --probe` 验证。
5. **禁止事项**：不在 mac-mini 上做开发实验；不直接改 DB 数据（除非有明确指令并先备份）；不动 me-mind 的 DB 原文。

### 6.1 改名后的 mac-mini 同步（2026-12-12 仓库已转入组织 jzj-os 并改名）

1. 各仓库只改远端地址即可（本地目录名不动）：`git -C <repo> remote set-url origin git@github.com:jzj-os/<新名>.git`。旧地址（zjjiang/xxx）会自动跳转，不改也能用，但建议改掉。
2.龙虾的 MCP 配置里如果有指向 `~/Projects/<旧名>` 的路径，**暂不改**——mac-mini 上目录没动，仍然有效。（等 mac-mini 切到 compose 部署后，MCP 一并从 stdio 路径换成 HTTP URL，见 deploy-mac-mini.md §8。）
3. 以后统一整理 mac-mini 部署时再改目录名；届时需要同步：launchd plist 路径、各仓库 `.env` 里的路径、龙虾 MCP 配置的 `--directory` 路径。
4. ⚠️ 教训（见 §8）：目录改名/移动后 `.venv` 会失效（可执行脚本的 shebang 写死绝对路径），需要 `rm -rf .venv && uv sync` 重建。

## 7. 环境变量登记（跨机器有语义的）

| 变量 | 仓库 | 语义 | 开发机 | mac-mini |
|---|---|---|---|---|
| `PIPES_EXPORT_GIT` | feed-curator | `1`/`true` 才允许导出器 commit+push docs/pipes.json | 不配置（关闭） | `=1` ✅ 已生效（每日 02:08 自动导出） |
| `STEWARD_CREDI_URL` | steward | credi MCP 的 HTTP 端点（容器部署）；不配则退回 `STEWARD_CREDI_DIR`/`CMD` stdio 模式 | 不配置 | 容器内 `http://src-bills-mcp:9005/mcp`（compose 已配） |
| `STEWARD_CREDI_DIR` / `STEWARD_CREDI_CMD` | steward | credi-insights MCP 子进程的路径与命令（stdio 模式） | 默认 `~/Projects/jzj-os/src-bills` | ❓路径是否一致 |
| `CURATOR_BASE_URL` | deputy | feed-curator 地址，默认 `127.0.0.1:9003` | 默认 | ❓ |

各仓库其余 env（DB URL、API key）见各自 `.env.example`，不入本表。

## 8. 故障档案

| 日期 | 现象 | 根因 | 处置 | 教训 |
|---|---|---|---|---|
| 2026-12-05 | feed-curator 反复出现 pipes.json 冲突、detached HEAD、卡死的 rebase | 开发机与 mac-mini 的 pipe_export 都在自动 commit+push，两机 DB 配置分叉互相打架 | 开发机服务停止；PR #28 加 `PIPES_EXPORT_GIT` 门禁（默认关，生产显式开）；配置口径定为 mac-mini 准 | 多机自动写同一文件必须有单写方门禁 |
| 2026-12-05 | deputy `git push` 报 443 连不上 | 远端是 HTTPS，本机直连 GitHub 443 不通 | 远端改 SSH（`git remote set-url`） | 本机 git 一律 SSH；steward 待切换 |
| 2026-12-05 | we-mp-rss push 被拒 | fork main 跟着上游同步了 54 个提交，本地落后 | fetch 后把本地修改变基到 origin/main 再推 | fork 型仓库先 fetch 看远端，别急着推 |
| 2026-12-12 | 仓库搬进 ~/Projects/jzj-os/ 后 src-feeds 起不来，报 apscheduler 找不到 | `.venv` 不认搬过家的路径：`bin/uvicorn` 等可执行脚本的 shebang 写死旧绝对路径 | `rm -rf .venv && uv sync` 重建（me-life 同样处理） | 目录移动/改名后必须重建 Python venv |
| 2026-12-12 | docker pull 基础镜像无限挂起（Docker Hub 直连不通），daocloud 镜像源直连可达但 daemon 内不走 | Docker daemon 不走 shell 代理，本机 443 到 registry-1.docker.io 黑洞 | Docker Desktop 设置手动代理 `http://127.0.0.1:7897`（settings-store.json，与 uv sync 同一套 Clash），重启生效 | daemon 级流量要配 daemon 级代理；Ubuntu 镜像内 PyPI/npm 已内置清华/腾讯源不受影响 |
| 2026-12-12 | docker build 全部报 ENOSPC / overlay2 write error，daemon 假死 | 磁盘 228G 用 199G，Docker 构建层把剩余空间吃完 | `docker builder prune -f` + `docker image prune -f` 腾出 ~3GB；剩余大镜像改到 mac-mini 首建 | 磁盘 <5GB 时别跑 docker build；本机验证完的镜像及时 `docker rmi` |
| 2026-12-12 | src-feeds 重建 venv 时 uv sync 反复超时（watchfiles/sqlalchemy/uvloop 下载失败） | uv.lock 钉死官方 PyPI 地址，换清华镜像无效，直连官方源过慢 | `HTTPS_PROXY=http://127.0.0.1:7897 uv sync` 走 Clash 代理 | 国内网络下 uv sync 用代理，不动 uv.lock |
| 2026-12-12 | launchd 的 feed-curator 在旧路径已消失的情况下仍在运行 | Mac 重启时 RunAtLoad 拉起，进程引用的是启动时还存在的旧路径 | 修 plist 路径 → bootout → bootstrap | launchd 引用的路径要跟目录改名同步修 |
