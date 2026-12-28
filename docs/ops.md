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

> 本表是端口的**唯一真源**：其他文档只引用本节，不重列端口（2026-12-16 起，消灭第二真源）。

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

### mac-mini ✅（2026-12-13 已完成 docker-compose 一键化并实测回填）

| 服务 | 端口 | 运行方式 | 状态与备注 |
|---|---|---|---|
| 统一 MySQL `jzj-mysql` 容器 | 3306（另 13306 兼容口） | mysql:8.4 容器，数据 bind mount `~/data/mysql/` | feed_curator（legacy 留档）/ **feed_curator_v2（真实库）** / we_mp_rss / credi_insights 四库合一 |
| Postgres `jzj-postgres` 容器 | 5432 | postgres:17-alpine（override），数据 bind mount `~/data/postgres/` | order_scout 库，仅 src-gigs 用 |
| 龙虾 OpenClaw 网关 | 18789 | launchd `ai.openclaw.gateway`，宿主机原生 | MCP 已全 HTTP（见 §6） |
| 全部应用服务 | 见 deploy/docker-compose.yml | `docker compose -f deploy/docker-compose.yml -f deploy/docker-compose.override.yml` | me-goals 8902 / me-todo 8899 / me-life 8901 / me-mind 8903 / src-feeds 9003 / src-we-mp-rss 9001 / src-gigs 3100 / src-bills 8913 / src-bills-mcp 9005 / rsshub 1200 |
| Langfuse 观测栈（2026-12-16 起） | web 3000（局域网）；worker 3030 / clickhouse 8123+9000 / minio 9090+9091(控制台) / redis 6379 / pg 5433 均 127.0.0.1 | `docker compose -f deploy/langfuse/docker-compose.yml --env-file deploy/langfuse/.env`（独立栈，6 容器，内存合计上限 ~4.7g） | 数据命名卷；升级/排障见 deploy-mac-mini.md §13 |

本机 override（`deploy/docker-compose.override.yml`，不进 git）承担：postgres 容器 + 数据目录、src-bills-mcp 的 9005 暴露。其余历史差异（v2 库、旧 launchd/pm2/手动部署、旧目录）已全部清理。

## 3. 通用守则（所有 AI 操作者必读）

### 3.0 规范怎么生效（到达率，2026-12-16 起）

规范不会自动到达 AI——AI 只读「被注入或被指引」的文档。每个执行者必须有一条
到达路径，新 AI 接入先对这张表补齐注入层，规范才算对它生效：

| 执行者 | 注入层（自动加载/常驻） | 必读文档 |
|---|---|---|
| 开发机 Claude Code | 各仓库 `CLAUDE.md`（会话自动加载），os-hub 的文档地图指向本规范 | 本节 + §4 Git 规矩 + 目标仓库 CLAUDE.md |
| mac-mini 运维窗口 AI | mini 上的全局 `~/.claude/CLAUDE.md`，由 `deploy/CLAUDE-mini.md` 模板安装（见 §6） | [deploy-mac-mini.md](deploy-mac-mini.md) + [deploy-log.md](deploy-log.md) 台账 |
| 龙虾（OpenClaw） | openclaw 系统提示，硬规矩模板见 `deploy/lobster-rules.md`（部署动作写入，见 deploy-mac-mini.md §8.1） | 下方守则 1–6 的浓缩版已在其系统提示里 |

**规范写法铁律**：每条规矩要么**机器可核查**（如台账快照 vs `git log` HEAD，
不照做会露馅），要么在**动作发生的那份文档里重申**（发布单自带「执行完记台账」，
执行者读到单子时规矩就在眼前）。两条都不占的软规矩视为不生效，写进来没用。

1. **改代码前先读目标仓库的 CLAUDE.md**。规矩是仓库级而非全局的。
2. **网络**：本机直连 GitHub 443 不通（有 Clash Verge 代理但 git 不走）。**git 一律用 SSH 远端**（`git@github.com:jzj-os/...`）；克隆上游可走 gh-proxy。9 个仓库均为 SSH，且已在组织 `jzj-os` 下。
3. **数据不出家门**：所有 DB 数据、`.env`、API key 只在本机。禁止把 DB 文件、key、me-mind 相关内容提交进 git 或发给外部服务。
4. **先看再动**：对服务做 stop/restart、对 DB 做写操作、对仓库做 reset 之前，先确认当前状态（进程、分支、未提交改动），并把要做的操作说清楚。
5. **改动留痕**：任何排障动作和结论记到 §8 故障档案，不重复踩坑。
6. **部署记账**：mac-mini 每次部署完成后，当场更新 `docs/deploy-log.md`（顶部
   「当前线上快照」+ 追加一条历史，模板在文件内）。mini 上的 Claude Code 干活前
   先读台账、核对快照与实际 `git log` HEAD——不一致先补账再干活。

## 4. Git 规矩

**2026-12-12 起全局收紧：所有仓库（含 os-hub）一律分支 + PR，禁止直接 push main。** PR 由用户本人合并。

**2026-12-18 起全局规矩：合并到 main 必须由用户本人执行。** AI（任何窗口：开发机 / mini / 龙虾）一律不调用 merge——开完 PR 即停，回执里附 PR 链接提醒用户点击。此前临时授权过的「AI 代合并」作废。

**2026-12-17 起全局规矩：发布一律从 main。** 任何部署（mini / 开发机 / 容器）的源只能是各仓库**已合并进 main 的 HEAD**：

- 禁止从 feature 分支部署；禁止把本地游离改动、未合并 commit 直接上线
- 部署前核对：`git fetch && git log -1` 的本地 HEAD 与 `origin/main` 一致（发布单涉及几个仓库就核几个）
- 发现游离改动（mini 本地 tweak、stash、未推分支）：先分支 + PR 合并进 main，再部署——先例：2026-12-17 记录处部署时发现的 mini 本地 hotfix → `fix/trace-args-bash32`（agent-crew PR #16）
- 紧急修复也不例外：先斩后奏的，事后必须补 PR 合并进 main 并在台账注明（记账规矩 4）
- 版本口径与此一致：部署版本 = git pull 后的 main HEAD（deploy-log.md 记账规矩 3）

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

## 6. mac-mini 规矩（操作全在 deploy 手册，这里只立规矩）

> **名分（2026-12-16 起）**：mac-mini 的一切操作入口是 [deploy-mac-mini.md](deploy-mac-mini.md)
> （部署/升级/日常运维）+ [deploy-log.md](deploy-log.md)（台账）。本节不再重复操作步骤。

1. **注入层**：mini 运维窗口 AI 的 `~/.claude/CLAUDE.md` 由 `deploy/CLAUDE-mini.md`
   模板负责（内容 = 本节禁止事项 + 台账规矩的浓缩）。手动安装/更新：
   `cp deploy/CLAUDE-mini.md ~/.claude/CLAUDE.md`（mini 上已有全局 CLAUDE.md 时并进去，
   不要盲目覆盖）。模板改动进 git，同步到 mini 是部署动作（记台账）。
2. **禁止事项**：不在 mini 上做开发实验；不直接改 DB 数据（除非有明确指令并先备份）；
   不动 me-mind 的 DB 原文；`bin/os` 是开发机工具，mini 不用。
3. **Git**：mini 上只 pull 不 push——所有改动走分支 + PR（§4），由用户在开发机侧合并。
4. **src-feeds 生产机**：`.env` 的 `PIPES_EXPORT_GIT` 语义与两机口径见 §7；导出静默跳过
   **不是故障，是门禁**（run_log kind='export' 的 error 字段会注明）。
5. **龙虾**：配置与 MCP 改动方法见 deploy-mac-mini.md §8；硬规矩注入见其 §8.1。

> 历史归档：2026-12-12 仓库改名后的 mac-mini 同步步骤（改远端、暂缓目录名等）已执行完毕，
> 原文见 git 历史（本文档 2026-12-16 之前的版本）；`.venv` 失效教训在 §8 故障档案。

## 7. 环境变量登记（跨机器有语义的）

| 变量 | 仓库 | 语义 | 开发机 | mac-mini |
|---|---|---|---|---|
| `PIPES_EXPORT_GIT` | feed-curator | 导出门禁：`1`/`true` 才允许导出器 commit+push docs/pipes.json。**缺失/为 0 时每日导出静默跳过——不是故障，是门禁**（run_log kind='export' 的 error 字段注明） | 不配置（关闭） | `=0`（2026-12-14 容器化后容器内无 git，推送导出关闭；每日自动导出随之停用） |
| `STEWARD_CREDI_URL` | steward | credi MCP 的 HTTP 端点（容器部署）；不配则退回 `STEWARD_CREDI_DIR`/`CMD` stdio 模式 | 不配置 | 容器内 `http://src-bills-mcp:9005/mcp`（compose 已配） |
| `STEWARD_CREDI_DIR` / `STEWARD_CREDI_CMD` | steward | credi-insights MCP 子进程的路径与命令（stdio 模式） | 默认 `~/Projects/jzj-os/src-bills` | ❓路径是否一致 |
| `CURATOR_BASE_URL` | deputy | feed-curator 地址，默认 `127.0.0.1:9003` | 默认 | ❓ |
| `LLM_API_KEY` / `LLM_BASE_URL` / `LLM_MODEL` / `LLM_DISABLE_THINKING` | feed-curator | 判定管线 LLM 供应商（OpenAI chat/completions 兼容）；mac-mini 现用火山云 Ark `Kimi-K3.2-Flash` + 禁思考（base=`api/plan/v3`，thinking disabled 参数 Ark Kimi 实测兼容） | 不配置（DeepSeek 默认） | 已配置 ✅（2026-12-24 自智谱 GLM `glm-5.3-flash` 换火山云 Kimi，GLM key 同日退役；军情处 pi models.json 同步换 volcano provider，同日完成） |
| `ANTHROPIC_AUTH_TOKEN` | agent-crew（pi 助理凭据） | 智谱 API key，经 `~/.pi/agent/models.json` 的 zhipu provider `$ANTHROPIC_AUTH_TOKEN` 插值读取；**pi 不认 `ANTHROPIC_BASE_URL`**（会直打官方 API 报 403），base URL 只能写在 models.json 里（deploy-mac-mini.md §11.1 环境档案） | shell 环境已有 ✅ | ❓ 待配（launchctl setenv 或 launchd plist） |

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
| 2026-12-13 | compose build 全部失败：`../<repo>` 相对 deploy/ 解析到 os-hub 里面 | 主 compose build context 与实际仓库布局（~/Projects/jzj-os/<repo>）差一层 | 修主 compose 为 `../../<repo>`（PR fix/compose-mac-mini）；期间用 override 顶 | compose 路径要以 bootstrap.sh 的实际 clone 布局为准 |
| 2026-12-13 | src-we-mp-rss 镜像构建失败：install.sh 直连 archive.ubuntu.com | 上游 base-full(Ubuntu jammy) 的 apt 源在国内不可达 | 仓库分支 `fix/apt-mirror`：Dockerfile sed 换清华源 + PLAYWRIGHT_DOWNLOAD_HOST=npmmirror | 上游镜像内置脚本绕不开，构建期网络问题要在 Dockerfile 层解决 |
| 2026-12-13 | me-todo 镜像构建失败：uv.lock not found | 仓库根本没提交 uv.lock（Dockerfile COPY 它） | 本机从旧 deputy 目录拷入（未入库，待提 PR 补） | Dockerfile COPY 的文件必须在 git 里 |
| 2026-12-13 | src-bills 容器 unhealthy 但宿主机 curl 200 | Next standalone 绑了容器自带 HOSTNAME 环境变量解析出的容器 IP，容器内 127.0.0.1 不通 | compose 显式 `HOSTNAME: 0.0.0.0` | Next standalone 部署记得覆盖 HOSTNAME |
| 2026-12-13 | src-bills / src-gigs-server 健康检查永远失败 | 镜像(node:22-slim)无 curl；gigs 根路径无路由 | 改 node fetch 健康检查；gigs 打 /api/v1/health | 健康检查命令依赖的工具要先确认镜像里有 |
| 2026-12-13 | "feed-curator 语料库被清空"假警报（doc/article/paper 等全 0 行） | 真实生产库一直是旧 MySQL 里的 feed_curator_v2，统一迁移时只迁了 9 月已停更的 legacy feed_curator，v2 留在旧卷未迁 | 从旧卷临时 MySQL 全量 dump v2 导入统一库，11 表逐行对账一致；pipe.config 地址同步改容器视角（src-we-mp-rss:9001 / rsshub:1200） | 迁移前必须盘清"哪个库是活的"（看旧服务真实连接串），不能只按文档/库名推断；迁移类操作前先做卷级快照 |
| 2026-12-14 | src-feeds 首次 MCP 检索后整站挂起（/health、MCP、REST 全部超时），CPU ~150%，重启才恢复 | 检索索引是进程内同步重建：jieba 纯 Python 分词占住 GIL，uvicorn 事件循环被饿死；索引按 3k 语料设计「秒级重建」，v2 真实库 5.3 万文档、重建分钟级 | src-feeds#30：重建移到独立子进程，检索路径只踢起后台构建并立即用旧索引应答；`SEARCH_INDEX_SYNC_BUILD=1` 留同步逃生阀 | 索引/缓存类「秒级」设计必须用真实生产规模回归；纯 Python CPU 工作放在 uvicorn 进程内会拖垮全站 |
| 2026-12-14 | 判定管线全挂：run_log 大量 401 Authorization Required（api.deepseek.com） | 旧 DeepSeek API key 失效；且 LLMClient 硬编码 DeepSeek base_url/model，无法换供应商 | src-feeds#29 + os-hub compose：`LLM_API_KEY/LLM_BASE_URL/LLM_MODEL/LLM_DISABLE_THINKING` 环境变量化，切换智谱 GLM（glm-5.3-flash，禁 thinking 防推理烧光 JSON 预算），容器内实测判定返回结构正确 | 供应商凭据会过期，代码里留环境变量逃生口；推理型模型配固定 max_tokens 必须关思考 |
| 2026-12-14 | src-feeds 每分钟打印「已启动每日源清单导出」，run_log 积累大量 failed | 容器内没有 git 二进制，导出必失败；到期检查看「上次成功 done」，永不到期 → 每分钟重试 | deploy .env `PIPES_EXPORT_GIT=0`（跳过 git 导出，直接记 done） | 定时任务的防重入条件不能只依赖「成功才更新」；容器里缺失的宿主机工具要在部署清单里显式登记 |
| 2026-12-16 | 账房冒烟报「财务数据源连接断开（Connection closed ×2）」 | me-life steward 的 finance 工具默认 stdio 模式在 src-bills 目录拉 `npx tsx mcp-server.ts`，mini 上该 checkout 无 node_modules，子进程 MODULE_NOT_FOUND 即死 | steward 启动命令注入 `STEWARD_CREDI_URL=http://127.0.0.1:9005/mcp` 走 URL 模式（容器）；credi 本体同改 HTTP 9005 | src- 仓库的宿主机 stdio 依赖（node_modules/prisma）mini 上不维护，跨进程调用一律优先走已部署容器的 HTTP MCP |
| 2026-12-16 | Docker Desktop 进程整体消失、daemon 不可达（langfuse 上线后当晚 + 账房部署中各一次，共两次） | 未知；疑似 VM 内存 8GB 扛 22 容器+观测栈压力（两次都发生在多容器高负载期） | `open -a Docker` 重启，容器 restart 策略自愈，无需人工逐个拉起 | VM 内存调 12GB（待用户在 Docker Desktop 设置操作）；重启后先 `docker ps` 核对全量再继续部署 |
| 2026-12-17 | 记录处冒烟数据「消失」：直跑 run-life.sh 写入成功但 8901 看板看不到 | me-life/me-mind stdio MCP 的 DB 路径默认 cwd 相对（me-life/data/steward.db、data/anchor.db），与看板容器的 deploy/volumes 卷库是两个文件（split-brain） | .pi/mcp.json 的 steward/anchor 启动命令显式注入 STEWARD_DB/ANCHOR_DB 指 deploy/volumes 真库；游离库文件隔离为 .bak，真库测试数据清理 | 带 DB 的 stdio MCP 在容器化部署的机器上，路径必须在启动命令显式锚定到容器卷真库；「写成功了」要对着看板/API 核验，不能只看本地 sqlite |
| 2026-12-18 | 补丁单 B1 首测「巡检无事」失真：真库种了到期冲动探针但巡检不报 | 残留空游离库 me-mind/data/anchor.db（记录处冒烟时 stdio 默认路径产物，1 页零数据）按 D6「兄弟仓库 data/ 优先」的文件存在性选择压过 deploy/volumes 真库，patrol 读空库全静默 | 确认空壳（sqlite_master=0 行）后删除，真库接管，重测全过 | 路径解析按「存在性优先」会被任何游离空文件静默遮蔽；resolveDb 应 volumes 优先或做非空校验；清游离库是 mini 标准收尾动作 |
| 2026-12-18 | 晨报冒烟荐文降级「语料库无响应」；jzj-src-feeds Up 7h unhealthy、healthcheck 5s 超时、GLM 判定 400 刷屏 | 凌晨 Docker Desktop 重启后容器 web 层挂起（挂起类事故再现，同 2026-12-14 族）；GLM 400 为伴随现象，根因待观察 | `docker restart jzj-src-feeds` → healthy、9003 /health=200；「降级不判整链失败」设计首次实战验证 | 挂起类故障重启是标准处置；伴随的 400 若复发需查上游 API/key；agent 侧降级话术可靠（如实报不编造） |
| 2026-12-18 | Docker daemon 当天第二次整体退出（史上第三次），账务分析冒烟首跑 credi/curator 全断 | 未知；疑似 VM 8GB 内存扛 22 容器 + 观测栈，多容器高负载期必崩的规律越来越明显 | `open -a Docker` 恢复、22 容器自愈；数据源 healthy 后重跑冒烟通过 | VM 内存 12GB 从建议升级为应办；建议配 daemon 看门狗（launchd/cron 探测 docker info 失败即 open -a Docker），待用户拍板 |
| 2026-12-19 | 「推荐接口一直挂」：荐文 recommend_articles 必超时（军情处晨报荐文段长期降级） | analysis 表 1456 万行，`GROUP BY doc_id MAX(id)` 无覆盖索引全扫 1200 万行 >300s（MCP 60s 必死）；判定管线日夜写表单调劣化；叠加 daemon 崩溃后 src-feeds 启动冻死新模式 | 在线 DDL 加 idx_analysis_doc_status_id(doc_id,status,id)（>300s→6.55s，Using index for group-by）；重启 src-feeds；上 Docker 看门狗（launchd 60s，daemon 掉自动拉起 + src-feeds 连续 2 次 unhealthy 自动重启） | 千万行表的聚合查询必须有覆盖索引并纳入 migration；慢查询会烧 CPU 连累全 VM；「一直挂」类症状先用 EXPLAIN+直跑 SQL 量化，别停在容器层 |
| 2026-12-26 | 微信报「Couldn't sign in to the AI service」，默认 Ark Kimi 请求连续 401；配置文件、gateway health 均正常 | OpenClaw 2026.12.12 的实际生效凭据优先取 `~/.openclaw/state/openclaw.sqlite` 的 `ark:default` auth profile，其中仍是旧 key；全局与 agent 级 models.json 虽已同步新 key，但不等于 runtime profile 已更新 | 本地备份配置与 SQLite 后，经 `openclaw models auth paste-api-key --provider ark --profile-id ark:default` 用已直连验证 200 的 models.json key 在线刷新 profile；原微信会话不指定模型复测回复正常，无需重启 | 供应商/凭据排障必须看 `openclaw models status` 的 **effective profile vs models.json**，不能只 diff 配置文件；`models auth activate` 是 offline-only，gateway 在线时不可用来收尾；禁止手改认证 SQLite |
| 2026-12-28 | 发布单 202612281825 的 E10 首次报 `Unknown provider "zhipu"`；按线上模型覆盖重跑后，因新增段出现「相对试点计划的实测增量」而未获 `E10 PASS` | 测试默认仍为旧 `zhipu/glm-5.3-flash`，与 mini `volcano/Kimi-K3.2-Flash` 不一致；覆盖后旧计划标题以比较措辞进入新增段，命中 `doesNotMatch` 断言 | 仅使用测试既有 `CAREER_MODEL_ARGS` 覆盖，未改代码或放宽断言；V4 判失败，未重启 gateway；按单回滚 #34 并开 agent-crew#35，待用户合并后同步和重载 | 隔离测试默认模型须随供应商切换更新；断言失败即使疑似措辞误报也不能自行放宽，需开发修复并重跑完整 E10 |
