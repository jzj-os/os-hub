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

```
mac-mini（宿主机）
├── 龙虾 OpenClaw（原生，不在容器里）── 微信入口、心跳、Tailscale Serve
├── MySQL（brew 3306）· Postgres（brew 5432）        ← 数据库层不动，旧数据零迁移
├── Chrome 调试浏览器（9222，src-gigs 采集搭车）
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

## 9. 日常运维

- **更新代码**：改完代码推 main 后，mac-mini 上重跑 `./bootstrap.sh`（pull + build + up，只重建有变化的镜像）。
- **日志**：`docker compose logs -f <服务名>`（服务名 = compose 里的 key）。
- **单服务重启**：`docker compose restart <服务名>`。
- **备份**：me-* 的库在 `deploy/volumes/<repo>/*.db`，直接拷文件（拷之前停对应容器或确保无写入）；src-* 在宿主机 MySQL/Postgres，按原习惯备份。
- **一键停/起**：`docker compose down` / `docker compose up -d`。
- bin/os 是**开发机**工具，mac-mini 不要用它；本手册是 mac-mini 的唯一运维入口。

## 10. 已知边界

- src-bills 端口：镜像内是 8913。若旧部署用 3000 且龙虾/看板习惯没改，把 compose 里
  `127.0.0.1:8913:8913` 改成 `127.0.0.1:3000:8913` 即可，容器内不用动。
- src-gigs worker 的采集依赖宿主机 Chrome 调试浏览器（9222 常开）；不需要商机采集时
  worker 起着也无妨。
- RSSHub 容器只绑 127.0.0.1。src-feeds 的 pipes 配置里如果写的是 `localhost:1200`，
  容器内 localhost 不通，需要改成 `host.docker.internal:1200`（在 src-feeds 看板/DB 配置里改，不用改代码）。
- OpenViking、Langfuse、agent-crew（两个 pi 助理）还没进这份 compose，等 P2/P3。

## 11. 军情处 agent 上 mini（agent-crew，2026-12-14 起）

> 军情处 = 事业助理的第一个模块（研报/荐文双 loop），pi 装配，**宿主机原生跑，不进容器**
> （容器跑服务、宿主机跑 agent——agent 只连 HTTP MCP，无状态无卷，容器化无收益）。
> 设计真源：agent-crew `agents/career/docs/intel-loop.md`。

### 11.1 前置

1. §4 compose 已部署且验证通过：deputy `127.0.0.1:8899`、src-feeds `127.0.0.1:9003` 都健康
2. src-feeds 容器的 `DEEPSEEK_API_KEY` 已配置（§2 盘点项）——**判定管线没跑过的话，
   军情处只有关键词召回，没有领域/星级过滤**（进容器跑
   `POST http://127.0.0.1:9003/api/analyze/run` 触发全量判定，1.5 万篇约 2–4 小时）
3. mini 上 git 走 SSH（§3 规矩一致）

### 11.2 部署步骤

```bash
# ① 克隆 agent-crew（private，SSH）
cd ~/Projects && git clone git@github.com:jzj-os/agent-crew.git && cd agent-crew

# ② 装 pi；模型统一 glm-5.3-flash（智谱 anthropic 兼容端点）
brew install pi          # 或 npm -g，以 pi 官方为准
#    关键：pi 不认 ANTHROPIC_BASE_URL 环境变量（2026-12-14 实测，会直打官方 API 报
#    403 Request not allowed）。必须用 ~/.pi/agent/models.json 注册 zhipu provider：
#   {
#     "providers": {
#       "zhipu": {
#         "name": "智谱 GLM（anthropic 兼容端点）",
#         "baseUrl": "https://open.bigmodel.cn/api/anthropic",
#         "api": "anthropic-messages",
#         "apiKey": "$ANTHROPIC_AUTH_TOKEN",
#         "models": [{ "id": "glm-5.3-flash", "name": "GLM-5.3 Flash",
#                      "reasoning": true, "contextWindow": 200000,
#                      "maxTokens": 65536, "input": ["text"] }]
#       }
#     }
#   }
#    并保证 launchd/openclaw 运行环境里有 ANTHROPIC_AUTH_TOKEN（智谱 key，
#    开发机上它已在 shell 环境里；mini 上用 launchctl setenv 或 launchd plist 配）

# ③ 配 pi 项目信任（非交互模式连项目级 MCP 必需）
#    ~/.pi/agent/trust.json 加一行（路径按实际 clone 位置）：
#   { "<clone路径>/agent-crew": true }

# ④ 改项目 MCP 接线：deputy 容器是 HTTP，不是开发机的 stdio
#    编辑 agent-crew/.pi/mcp.json：
#   {
#     "mcpServers": {
#       "deputy":  { "url": "http://127.0.0.1:8899/mcp" },
#       "curator": { "url": "http://127.0.0.1:9003/mcp/" }
#     }
#   }
#    （curator 末尾斜杠必须带；deputy 若 307 重定向也补斜杠）

# ⑤ 验证连通（应显示 deputy/curator 各自工具列表且 connected）
pi mcp list

# ⑥ 模型连通冒烟（应回复「模型连通」四字）
bash agents/career/run-ops.sh -p --no-session "只回复四个字：模型连通"
```

### 11.2.1 部署完成后：记台账（必做）

更新 `docs/deploy-log.md`：改顶部「当前线上快照」+ 按文件内模板追加一条历史
（时间戳 + mini 本地各仓库 HEAD commit + 干了什么 + 新功能 + 验证 + 遗留）。
这是下次运维窗口的交接界面——不记账，下一个 Claude Code 就不知道线上是什么。

### 11.3 验证清单

```bash
cd <clone路径>/agent-crew

# 快速冒烟：研报问答（判定没跑完前走「关键词召回+如实降级」形态，属正常）
./agents/career/run.sh -p --no-session "具身智能最近有什么进展？"
# 期望：结论先行 + [doc:<id>] 引用 + confidence 如实；绝不编造

# 心跳（当日已答过会转「无到期问题」沉默，属正确行为）
./agents/career/run.sh -p --no-session "军情处：跑今日心跳"

# 全套 E2E（约 15–20 分钟，E1–E7 应全绿）
bash e2e/run-intel.sh
```

### 11.4 预设问题在 mini 重建

种子题不跨机迁移（配置口径 mini 为准）：在 deputy 看板（`127.0.0.1:8899`）逐道添加，
cadence 配 daily。字段含义见 agent-crew `agents/career/docs/intel-loop.md` §3
（title / prompt / cadence / filter：domain、kinds、days、max_docs）。

### 11.5 心跳接管（两阶段）

- **过渡**（现在就能用）：mini 上用 launchd plist 定时调
  `./agents/career/run.sh -p --no-session "军情处：跑今日心跳"`，每 30 分钟一次
  （没到期题零成本跳过； deputy/curator 任一不可用时报失败不重试）
- **正式**（待做）：包成 `ask(task, context)` MCP 挂到龙虾下，cron 由龙虾管
  （agent-crew intel-loop.md §8「暂不做」项，两 loop 稳定后做）

### 11.6 边界

- `agents/career/data/archive.db`（荐文/对话档）是本地文件，不迁移，从零开始
- 军情处禁用的工具清单在 run.sh 的 EXCLUDE（approve/reject + curator 写工具），
  改 run.sh 前先读 agent-crew CLAUDE.md
- agent-crew 的改动走分支 + PR（组织规矩），PR 由用户合

## 12. 讲武堂上 mini（作战处同批升级，2026-12-15 起）

> 前提：§11 已完成（agent 层已在 mini 跑，models.json / trust.json / .pi/mcp.json 齐备）。
> 讲武堂**零新基建**：不新增 MCP、不新增环境变量、不动 compose——纯 agent-crew 代码升级。
> 设计真源：agent-crew `agents/career/docs/dojo-loop.md`。

### 12.1 这次升级带来什么

| 项 | 内容 |
|---|---|
| 新组件 | `prompts/dojo.md` + `skills/dojo-syllabus`（备课）+ `skills/dojo-class`（授课）+ `run-dojo.sh` + `budget-gate-dojo.ts`（语料 ≤2 次/课） |
| ask() 路由升级 | 晨报 > 点兵/站会/复盘（作战）> 上课/大纲/学习/备课/课程（讲武堂）> 军情处默认 |
| 微信新玩法 | 「今天上课」「给我出大纲」「这个没懂」「懂了」（自评走门禁，AI 不得自评） |

### 12.2 部署步骤

```bash
# ① 前置确认：实现 PR 已合并（agent-crew main 含 run-dojo.sh 与 dojo skills）
git -C ~/Projects/jzj-os/agent-crew fetch origin && git -C ~/Projects/jzj-os/agent-crew log origin/main --oneline -3
#    （看不到 dojo 相关 commit 就停手等合并）

# ② 升级代码
git -C ~/Projects/jzj-os/agent-crew pull

# ③ 讲武堂模型连通冒烟（应正常开讲或如实报无主题；mini 无学习数据会走「无事出口」）
bash ~/Projects/jzj-os/agent-crew/agents/career/run-dojo.sh -p --no-session "今天上课"
#    期望：无 active 主题 → 如实说 + 建议建主题（这是正确行为，不算失败）

# ④ 重启龙虾的 career-ask 连接让新路由生效（ask-server.mjs 改了路由关键词）
openclaw mcp doctor career-ask --probe    # 或重启 openclaw gateway 后再 probe

# ⑤ 微信端验证（龙虾对话里发）：
#    「今天上课」→ 应回复无主题/建议建主题（无事出口）
#    「想学 <某主题>」→ 应出 add_track 提议 → deputy 看板门禁里可见，等你批
#    批完后「给我出大纲」→ set_curriculum 提议 → 批 → 「今天上课」→ 开讲

# ⑥（可选）跑讲武堂全套 e2e（约 30–40 分钟，会种删测试数据并自动清理）
bash ~/Projects/jzj-os/agent-crew/e2e/run-dojo.sh
```

### 12.3 记台账（必做，§11.2.1 同规矩）

部署完成后更新 `docs/deploy-log.md`：快照时间戳 + agent-crew 新 HEAD + 追加历史条目
（注明讲武堂上线 + ask() 路由升级）。

### 12.4 顺带可做（上一批遗留）

- 作战处 cron 入口（早点兵/晚复盘）未配——按 §11.5 正式方案给龙虾挂
  「跑今日晨报」与「复盘一下」两个定时任务（ask() 已支持，只差龙虾侧 cron）
- §11.4 预设问题在 deputy 看板添加（军情处心跳现在无题可答）

### 12.5 边界

- 讲武堂无本地档案、无定时任务（章程：学习由用户发起）；它的小结直落 deputy
  lesson_notes，大纲/自评走门禁——排障时先看 deputy 看板门禁队列
- 「AI 不得自评」是铁律：e2e dojo-e5 断言它。若发现 agent 未经用户确认就提 learned，
  立即记故障档案并回滚该 commit

## 13. 发布单机制（release note，2026-12-15 起）

每次要求部署，开发机侧 AI 出一份**自包含发布单**，用户把它丢给 mini 运维 agent 执行：

- **文件**：`docs/releases/<YYYYMMDDHHMM>-<slug>.md`，版本号 = 文件名（时间戳-主题）
- **内容**（模板见任一现有发布单，如 `202612152053-dojo.md`）：
  版本表（范围/依赖 commit/前置条件）→ 发布什么 → 部署步骤 → 验证清单 → 回滚 → 部署后记账
- **流程**：开发机出单 → 分支 + PR → 用户合并 → 用户对 mini agent 说
  「执行 `docs/releases/<版本号>.md`」→ 执行者按单干活，完成后回填单末「执行结果」
  并按 §11.2.1 记 `deploy-log.md`
- **两本账的分工**：release note = 指令单（这次怎么发，一次性）；
  deploy-log = 状态账（线上现在是什么，永远最新）。版本号互链。
