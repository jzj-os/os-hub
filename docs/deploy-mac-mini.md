# mac-mini 部署手册（docker-compose 一键化）

> 读者：mac-mini 运维窗口的 AI。这份手册自包含，按顺序执行即可。
> 配套文件：`deploy/docker-compose.yml`、`deploy/.env.example`、`deploy/bootstrap.sh`。
> 2026-12-12 定稿：全部应用进 compose，**龙虾（OpenClaw）与数据库留在宿主机**。
>
> **✅ 2026-12-13 切换已完成（本机实测）。** 与原方案的三处差异，以实际为准：
> 1. **数据库层也在容器里但数据落宿主机目录**：本机原库就是容器（非 brew），统一为
>    `jzj-mysql`（mysql:8.4，数据 `~/data/mysql/`，四库合一）+ `jzj-postgres`（postgres:17-alpine，
>    数据 `~/data/postgres/`，见 override）。"数据库不动"的含义=数据文件原地保留。
> 2. **src-feeds 连 feed_curator_v2**：v2 才是真实生产库；同名 feed_curator 是 2026-09
>    停更的 legacy 库。v2 的 pipe.config 地址是容器视角（src-we-mp-rss:9001 / rsshub:1200）。
> 3. 本机多一个 `deploy/docker-compose.override.yml`（不进 git）：postgres 容器、
>    src-bills-mcp 暴露 9005。主 compose 本身已按实测修正（build 路径、HOSTNAME、
>    健康检查、worker env、mcp HTTP 入口）。备份：`~/data/backup-20261212/`。

## 1. 部署形态

> 端口的唯一真源是 [ops.md](ops.md) §2 总表，下图只示意部署形态。

```
mac-mini（宿主机）
├── 龙虾 OpenClaw（原生，不在容器里）── 微信入口、心跳、Tailscale Serve
├── jzj-mysql（mysql:8.4 容器，3306/13306，数据 ~/data/mysql/，四库合一）
├── jzj-postgres（postgres:17-alpine 容器，5432，数据 ~/data/postgres/，override）
├── Chrome 调试浏览器（9222，src-gigs 采集搭车）
├── agent 层：agent-crew（pi 助理，宿主机原生，不进容器，2026-12-14 起）
├── Langfuse 观测栈（deploy/langfuse/ 独立 compose，web 3000，2026-12-16 起）
└── docker compose「jzj-os」（应用层全部容器化，端口只绑 127.0.0.1）
     ├── me-goals        8902   看板 + MCP(/mcp)
     ├── me-todo         8899   看板 + MCP(/mcp)
     ├── me-life         8901   看板 + MCP(/mcp)
     ├── me-mind         8903   看板 + MCP(/mcp)
     ├── src-feeds       9003   API + MCP(/mcp)（原有方式不变）
     ├── src-we-mp-rss   9001
     ├── src-gigs-server 3100   + worker（不占端口）
     ├── src-bills       8913
     ├── src-bills-mcp   （容器内 9005，只给 me-life 用，不暴露宿主机）
     └── rsshub          1200
```

容器 → 宿主机数据库走 `host.docker.internal`；容器间互访走 compose 服务名。
「数据库层不动」的含义 = **数据文件原地保留**（旧库本就是容器，统一成 jzj-mysql/jzj-postgres
后 bind mount 原目录，零迁移）。

## 2. 第一步：盘点现状（动手前必做）

旧部署是手动 launchd/pm2/venv，文档里标 ❓ 的项都在这里补齐。逐项记录到 ops.md §2：

1. `launchctl list | grep -Ei 'compass|deputy|steward|anchor|feed|scout|credi|we-mp'` —— 旧服务在跑的有哪些、plist 路径
2. `docker ps -a` —— 现有容器（旧 rsshub？旧 we-mp-rss / db-mp？）
3. 旧代码目录在哪（`ls ~/Projects`，可能是 `~/Projects/jzj-os` 或旧名目录），记下各仓库路径
4. MySQL：`mysql -uroot -p -e "show databases"` —— feed_curator / credi_insights / we_mp_rss 哪些存在，root 密码是什么
5. Postgres：order_scout 库与账号是否存在（`\l`）
6. 各旧服务的环境变量从哪来（plist 里？.env 文件？）—— 特别是 src-feeds 的 `DATABASE_URL`、`DEEPSEEK_API_KEY`、`WEWE_PASSWORD`，src-gigs 的 `ADMIN_PASSWORD` / `COOKIE_SECRET` / LLM 配置
7. pm2：`pm2 list`（src-bills 可能是 pm2 跑的，端口 3000 或 8913）

**盘点结果直接决定 .env 怎么填**（第 4 步），不许跳过。

## 3. 前置条件

- Docker 已装并在运行（`docker version`）
- **磁盘余量 ≥ 10GB**：首次构建 9 个镜像（含 playwright/chromium 的 we-mp-rss）很占空间；
  不够时先 `docker builder prune -f` 清构建缓存
- Git 能拉 GitHub（旧部署既然能 `git pull` 就说明已配好；不行就配 SSH key）
- `~/Projects/jzj-os` 目录（bootstrap 会把 10 个仓库 clone/pull 到它的上一级）

> **镜像不在开发机预构建**：开发机磁盘已满，9 个镜像全部由 bootstrap.sh 在本机首次
> 构建。基础镜像（python:3.12-slim、node:22-slim、ghcr.io/rachelos/base-full、
> diygod/rsshub）需要能访问 Docker Hub / ghcr.io；拉不动时两条路：
> ① Docker Desktop 设置里配代理（开发机的做法：手动代理 `http://127.0.0.1:7897`）；
> ② 换镜像源拉再打标签，如
> `docker pull docker.m.daocloud.io/library/python:3.12-slim-bookworm && docker tag ... python:3.12-slim-bookworm`。
> 应用层依赖（PyPI/npm）Dockerfile 里已内置国内镜像源，不走外网。

## 4. 部署步骤

```bash
cd ~/Projects/jzj-os/os-hub/deploy
cp .env.example .env
# 按 §2 盘点结果填写 .env：所有 CHANGE_ME 换成真实值。
# 密码/连接串必须用旧服务正在用的，否则连不上现有库。
./bootstrap.sh
```

bootstrap.sh 做三件事：① 10 个仓库 clone/pull（`--ff-only`，有本地改动会报错停下来）；
② `docker compose build`；③ `docker compose up -d`。

## 5. 数据衔接（零迁移原则）

- **src-* 用现有 MySQL/Postgres**：连接串填 .env，容器直连，数据原地不动。
- **me-* 的 SQLite 要手动搬一次**：旧库文件是 `<旧仓库目录>/data/*.db`，
  拷进对应挂载点（文件名不变）：

| 旧库文件 | 拷到 |
|---|---|
| compass.db | deploy/volumes/me-goals/compass.db |
| deputy.db | deploy/volumes/me-todo/deputy.db |
| steward.db | deploy/volumes/me-life/steward.db |
| anchor.db | deploy/volumes/me-mind/anchor.db |

  拷之前**先停掉旧服务**（SQLite 被两个进程同时写会锁死）。we-mp-rss 若沿用旧
  MySQL 库，把 `WE_MP_RSS_DB` 改成 mysql 连接串；用容器 SQLite 就不用管。

## 6. 切换顺序（旧服务 → compose）

1. 数据衔接完成后：`launchctl bootout gui/$(id -u)/<旧 label>`（或 pm2 delete）停掉全部旧应用服务。**不要动 MySQL/Postgres/RSSHub 之外的宿主机数据库**。
2. 旧 rsshub 容器（独立 docker run 的）先 `docker rm -f rsshub`——端口 1200 冲突。
3. 旧 we-mp-rss / db-mp 容器若在跑：按 §5 决定去留后同样处理（9001 冲突）。
4. `./bootstrap.sh` 起全量，`docker compose ps` 看到全部 healthy/running。
5. 跑 §7 验证清单。
6. 全部通过后，**最后**改龙虾的 MCP 配置（§8）。

回滚：`docker compose down` → 重新起旧 launchd/plist（旧代码目录没删，随时能回）。

## 7. 验证清单

宿主机上逐条跑，全过才算切完：

```bash
curl -s http://127.0.0.1:8902/api/versions        # me-goals，返回 JSON 数组
curl -s http://127.0.0.1:8899/api/state           # me-todo，返回含 projects
curl -s http://127.0.0.1:8901/                    # me-life，200
curl -s "http://127.0.0.1:8903/api/checkins?days=1"   # me-mind，返回 JSON 数组
curl -s http://127.0.0.1:9003/health              # src-feeds，{"status":"ok"}
curl -s http://127.0.0.1:9001/                    # we-mp-rss，200（可能要登录，看响应是页面即可）
curl -s http://127.0.0.1:3100/api/v1/health       # src-gigs，{"success":true,...,"db":"ok"}（根路径无路由）
curl -s http://127.0.0.1:8913/                    # src-bills，200
docker compose exec me-goals curl -sf -X POST http://127.0.0.1:8902/mcp \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"smoke","version":"0"}}}'
  # me-goals 的 /mcp，响应里应有 "compass"
```

再抽查 we-mp-rss 的 RSS 是否还在更新、src-feeds 的每日导出是否正常
（`docs/pipes.json` 有新 commit，mac-mini 配了 `PIPES_EXPORT_GIT=1`）。

## 8. 龙虾（OpenClaw）配置改动

MCP 从「宿主机 stdio 子进程」改成「HTTP URL」，每个条目把
`command/args/cwd` 换成 `url`：

| MCP 名 | 新配置 |
|---|---|
| compass (me-goals) | `http://127.0.0.1:8902/mcp` |
| deputy (me-todo) | `http://127.0.0.1:8899/mcp` |
| steward (me-life) | `http://127.0.0.1:8901/mcp` |
| anchor (me-mind) | `http://127.0.0.1:8903/mcp` |
| feed-curator (src-feeds) | 不变（本来就是 `http://127.0.0.1:9003/mcp`） |

改完重启 OpenClaw，让龙虾随便调一个工具（比如 compass 的只读工具）确认连通。
注意：URL 必须带端口（如 `127.0.0.1:8902`），裸 `127.0.0.1` 会被 421 拒掉。

配置文件：`~/.openclaw/openclaw.json`；MCP 子命令与 `mcp.servers` 格式按 OpenClaw
2026.10+（参考 me-todo/docs/openclaw-setup.md），改完 `openclaw mcp doctor <name> --probe` 验证。

### 8.1 龙虾硬规矩注入（2026-12-16 起）

龙虾不会主动读 os-hub 文档，规矩要写进它的系统提示。模板：`deploy/lobster-rules.md`
（浓缩版守则：数据不出家门 / 操作先读 ops.md 对应节 / 部署走发布单 / 不碰 DB 原文）。
把它贴进 openclaw 系统提示（SOUL/系统 prompt 配置处）并验证龙虾能复述其中两条。
更新模板后同样操作，记台账。

## 9. 日常运维

> **名分**：本手册 + [deploy-log.md](deploy-log.md) 台账是 mac-mini 的唯一运维入口
> （名分声明见 ops.md §6；mini 禁止事项也在那里）。

- **更新代码（服务层）**：改完代码推 main 后，mac-mini 上重跑 `./bootstrap.sh`（pull + build + up，只重建有变化的镜像）。
- **更新代码（agent 层）**：`git -C ~/Projects/jzj-os/agent-crew pull`；若改了 `ask-server.mjs` 路由，`openclaw mcp doctor career-ask --probe` 或重启 gateway 生效。
- **日志**：`docker compose logs -f <服务名>`（服务名 = compose 里的 key）。
- **单服务重启**：`docker compose restart <服务名>`。
- **备份**：me-* 的库在 `deploy/volumes/<repo>/*.db`，直接拷文件（拷之前停对应容器或确保无写入）；src-* 在宿主机 MySQL/Postgres，按原习惯备份。
- **一键停/起**：`docker compose down` / `docker compose up -d`。
- bin/os 是**开发机**工具，mac-mini 不要用。
- **任何部署/升级做完，当场记台账**（deploy-log.md，文件内有记账规矩；发布单流程见 §12）。

## 10. 已知边界

- src-bills 端口：镜像内是 8913。若旧部署用 3000 且龙虾/看板习惯没改，把 compose 里
  `127.0.0.1:8913:8913` 改成 `127.0.0.1:3000:8913` 即可，容器内不用动。
- src-gigs worker 的采集依赖宿主机 Chrome 调试浏览器（9222 常开）；不需要商机采集时
  worker 起着也无妨。
- RSSHub 容器只绑 127.0.0.1。src-feeds 的 pipes 配置里如果写的是 `localhost:1200`，
  容器内 localhost 不通，需要改成 `host.docker.internal:1200`（在 src-feeds 看板/DB 配置里改，不用改代码）。
- OpenViking、Langfuse、agent-crew（两个 pi 助理）还没进这份 compose，等 P2/P3。

## 11. agent 层增量档案（2026-12-16 起改为索引制）

> **规矩**：本手册不再收 per-agent 部署长文——agent 层每次升级一律走 §12 发布单
> （自包含指令单），本节只留批次索引和环境档案。历史长文见 git 历史（2026-12-16 之前版本）。

| 批次 | 上线 | 内容 | 发布单 | 台账 |
|---|---|---|---|---|
| 军情处 + 作战处 | 2026-12-14 | pi 装配 + run.sh / run-ops.sh（研报/荐文/点兵/复盘）+ ask() 上龙虾 | —（早于发布单机制） | 202612141814 |
| 讲武堂 | 待执行 | run-dojo.sh + 备课/授课 skill + 语料预算闸 + ask() 路由升级 | `202612152053-dojo` | 待记 |

agent 层常备边界（排障先看这里）：

- **容器跑服务、宿主机跑 agent**：agent 只连 HTTP MCP，无状态无卷，容器化无收益
- agent-crew 改动走分支 + PR（组织规矩），用户合并；改 run.sh 前先读 agent-crew CLAUDE.md
- 军情处 `data/archive.db` 是本地文件不迁移；讲武堂无本地档案、无定时任务（章程：学习由用户发起）
- 「AI 不得自评」是讲武堂铁律（e2e dojo-e5 断言）；发现 agent 未经确认就提 learned，立即记 §8 故障档案并回滚该 commit
- 讲武堂排障先看 deputy 看板门禁队列（小结落 lesson_notes，大纲/自评走门禁）

### 11.1 环境档案（重装机/换机时的一次性配置）

pi 助理在 mini 上的四处一次性配置（clone agent-crew 之后）：

1. **pi + 模型**：装 pi；**pi 不认 `ANTHROPIC_BASE_URL`**（会直打官方 API 报 403
   Request not allowed），必须用 `~/.pi/agent/models.json` 注册 zhipu provider：

   ```json
   { "providers": { "zhipu": {
       "name": "智谱 GLM（anthropic 兼容端点）",
       "baseUrl": "https://open.bigmodel.cn/api/anthropic",
       "api": "anthropic-messages",
       "apiKey": "$ANTHROPIC_AUTH_TOKEN",
       "models": [{ "id": "glm-5.3-flash", "name": "GLM-5.3 Flash",
                    "reasoning": true, "contextWindow": 200000,
                    "maxTokens": 65536, "input": ["text"] }] } } }
   ```

   并保证 launchd/openclaw 运行环境里有 `ANTHROPIC_AUTH_TOKEN`（智谱 key；
   `launchctl setenv` 或 launchd plist 配置，登记见 ops.md §7）。
2. **pi 项目信任**（非交互模式连项目级 MCP 必需）：`~/.pi/agent/trust.json` 加
   `{ "<clone路径>/agent-crew": true }`
3. **项目 MCP 接线**（mini 是容器 HTTP，不是开发机的 stdio），编辑 `agent-crew/.pi/mcp.json`：

   ```json
   { "mcpServers": {
       "deputy":  { "url": "http://127.0.0.1:8899/mcp" },
       "curator": { "url": "http://127.0.0.1:9003/mcp/" } } }
   ```

   （curator 末尾斜杠必须带；deputy 若 307 重定向也补斜杠）
4. **验证**：`pi mcp list` 全 connected + `bash agents/career/run-ops.sh -p --no-session "只回复四个字：模型连通"`

mini 上遗留两项（2026-12-14 记账）：MySQL 备份 cron 未建；作战处 cron 入口未配
（口令与 cron 模板见 [usage.md](usage.md)，ask() 已支持，只差龙虾侧 cron）；
预设问题在 deputy 看板添加（军情处心跳无题可答）。

## 12. 发布单机制（release note，2026-12-15 起）

每次要求部署，开发机侧 AI 出一份**自包含发布单**，用户把它丢给 mini 运维 agent 执行：

- **文件**：`docs/releases/<YYYYMMDDHHMM>-<slug>.md`，版本号 = 文件名（时间戳-主题）
- **内容**（模板见任一现有发布单，如 `202612152053-dojo.md`）：
  版本表（范围/依赖 commit/前置条件）→ 发布什么 → 部署步骤 → 验证清单 → 回滚 → 部署后记账
- **流程**：开发机出单 → 分支 + PR → 用户合并 → 用户对 mini agent 说
  「执行 `docs/releases/<版本号>.md`」→ 执行者按单干活，完成后回填单末「执行结果」
  并按 deploy-log.md 内「记账规矩」记台账
- **2026-12-16 起硬规矩**：agent 层增量**只走发布单**，不再写进本手册正长文（§11 索引制）；
  服务层结构性变更（换库、换部署形态）才允许写进 §1–§10
- **两本账的分工**：release note = 指令单（这次怎么发，一次性）；
  deploy-log = 状态账（线上现在是什么，永远最新）。版本号互链。

## 13. Langfuse 观测栈（2026-12-16 起）

自托管 LLM observability（trace 不出家门）：事业助理的每次 pi 运行与龙虾的每次对话，
trace 落在 mini 本机的 Langfuse UI（`http://<mini-ip>:3000`）。

**架构**：

| 来源 | 埋点方式 | 落点 |
|---|---|---|
| 龙虾（OpenClaw） | 原生 `diagnostics-otel` 插件（OTLP/HTTP），openclaw.json 配置 | Langfuse `/api/public/otel/v1/traces`（Basic auth） |
| 两个助理（pi） | agent-crew `agents/shared/extensions/langfuse-trace.ts`（零依赖 extension，run 脚本检测到 `LANGFUSE_HOST` 才挂载，fire-and-forget 不影响业务） | Langfuse `/api/public/otel/v1/traces`（OTLP；trace 名 intel/ops/dojo/bills。v4 起旧 `/api/public/ingestion` 只收 score，见发布单 202612161910-langfuse-otel） |
| e2e | 不接（无 LANGFUSE_HOST 即零变化）；接线本身有独立冒烟 `e2e/run-langfuse-smoke.sh`（mock 端点，7 断言） | — |

**部署物**：`deploy/langfuse/`（compose + .env.example）。6 容器：web(3000)、worker、
ClickHouse、MinIO、Redis、Postgres——自官方 v4 compose 适配：去掉 AI 网关、pg 宿主机口
5433（5432 被 jzj-postgres 占）、命名卷、内存上限（合计 ≤4.7g）、日志轮转、
Langfuse 自身遥测关闭。

**排障**：

- 全部容器 healthy 但 UI 打不开 → 查 `.env` 的 `NEXTAUTH_URL` 必须是浏览器可达地址
- OTLP 端点挂起不响应（Langfuse 自托管已知问题 langfuse#9900）→ 先重启 langfuse-web；
  仍复现则暂时关掉龙虾侧 otel（pi 侧 ingestion 不受影响）并记 §8 故障档案
- trace 不出现 → `docker compose logs langfuse-worker`；pi 侧看 run 时是否带上了
  LANGFUSE_HOST（launchctl setenv 后要重启 openclaw gateway 才继承）

**备份/升级**：数据在命名卷，升级 `docker compose up -d --pull always`；
排障需要连库时 pg 走 `127.0.0.1:5433`。停用：`docker compose down`（保留数据），
`down -v` 才删数据。

## 14. 战机哨（RL 监测）部署（2026-12-27 代码就绪，未部署）

代码状态：三个仓库的 `feat/rl-monitor` 分支已实现并测试，**尚未合并 main、尚未部署**；合并前不得部署（§4 发布一律从 main）。设计与验收见 [rl-monitor.md](rl-monitor.md)，接口契约见 src-gigs `docs/design/10-rl-monitor.md`。

部署形态（分两种情况，先核实龙虾实际运行位置）：

- **采集机（本机 MacBook）**：运行浏览器、src-gigs worker、PostgreSQL。`pnpm db:migrate`（新增 RL 表）→ `pnpm cli rl:account add <site>` 绑定账号 → `pnpm cli rl:login <site> --wait` 由本人登录（页面自动离开登录页即判定成功；也可不加 `--wait`，登录后回终端按回车）→ `pnpm cli rl:check` 确认能读到项目与通知 → `pnpm cli rl:schedule <site> on` 开启调度（默认关闭；上海时间 08:00–23:00）。CLI 会自动读取仓库根目录的 `.env`。朗慧的项目列表公开可读，不需要登录。worker 每轮结束原子替换 `RL_MONITOR_SNAPSHOT`（默认 `~/Library/Application Support/RLMonitor/latest.json`）。
- **同机模式（龙虾与采集机是同一台）**：事业助理直接读默认路径，无需同步。**先交付这一种。**
- **分机模式（龙虾在 mini）**：只有在已有授权 SSH 通道时才做——用 SFTP 把脱敏快照同步到 mini 的 `~/.local/share/rl-monitor/latest.json`（先写临时文件再原子替换，拒绝旧版本覆盖）；mini 上安装 src-gigs 的 MCP 构建产物（`pnpm --filter @os/mcp build` → `apps/mcp/dist/main.cjs`，单文件、不依赖 node_modules），`.pi/mcp.json` 里注册为 `gigs` 并用 `RL_MONITOR_SNAPSHOT` 指向副本。**不要**把浏览器、数据库或登录凭据复制到 mini。断线时 MCP 会报告快照过期。

前置条件：两站（TalentsAI、晓天睿士）登录后的页面尚未现场核对，适配器对项目大厅 / 通知 / 账号识别点保持「待验」——部署后采集只会如实报告待验或未登录，不会读到项目。**先完成现场核对再开启调度。**

排障：

| 现象 | 处置 |
|---|---|
| 事业助理答「战机哨数据不可用」 | MCP 进程读不到快照：核对 worker 是否在跑、`RL_MONITOR_SNAPSHOT` 是否指向正确文件（看 `pnpm cli rl:report`） |
| 答「数据已过期」 | 快照超过 30 分钟没更新：看 worker 日志的 `rl-monitor 一轮完成`，或账号是否在限流退避 / 登录暂停（`pnpm cli rl:account list`） |
| 某站一直是 `待现场核对` / `identity_unknown` | 适配器的识别点或列表入口未核实：负责人登录后由实现者依据真实页面补齐 |
| `无法启动Edge浏览器` | 该平台要求 Edge：安装 Edge，或保持该站不启用；不会用 Chrome 代查 |

回滚：先停调度（`pnpm cli rl:schedule <site> off`，或直接停 worker），再移除 `.pi/mcp.json` 里的 `gigs` 挂载，最后回退 agent-crew 的专用路由；保留数据库里的历史数据与快照文件。
