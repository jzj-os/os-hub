# 部署台账（mac-mini 线上）

> 用途：mac-mini 运维窗口的 Claude Code **先读这个文件再干活**——顶部快照告诉你
> 线上现在是什么版本、最近变了什么；历史条目告诉你怎么走到这一步的。
> 手册本体：`docs/deploy-mac-mini.md`；运行手册：`docs/ops.md`。

## 当前线上快照

> **每次部署完成后更新本节 + 追加一条历史**（规矩见下）。

| 项 | 值 |
|---|---|
| 最后部署时间戳 | **202612161917**（langfuse-otel v2 接线升级；服务层 20261214 基线 + 观测栈/账房在跑） |
| 部署版本 | 服务层 `20261214` · agent 层 `20261216` · 观测栈 `20261216` |
| os-hub | `2c1a0f1` |
| agent-crew | `80231e0`（军情处+作战处+讲武堂+账房+ask() 路由 + **langfuse v4 OTLP tracing**，已上 mini） |
| 账房（生活助理） | agent 层内进程（run-bills.sh，无新端口）；双 MCP：steward(stdio uv)+credi(HTTP 9005) |
| me-todo（deputy） | 容器，镜像随 compose（代码在 me-todo 仓库） |
| src-feeds | 容器 `jzj-src-feeds`，LLM=智谱 glm-5.3-flash（禁思考）；检索索引出进程重建 |
| 健康状态 | 服务层全绿；agent 层 E1-E7+O 冒烟全绿（20261214 实测） |
| 注入层 | `~/.claude/CLAUDE.md`（CLAUDE-mini 副本）+ 龙虾 SOUL.md 硬规矩 4 条（20261216 验证通过） |

## 记账规矩（所有 AI 操作者必读）

1. **每次部署动作完成后，当场记一行**——由执行部署的 Claude Code 追加，不要攒批。
2. 一行 = 下方历史模板：**时间戳用紧凑格式 `YYYYMMDDHHMM`**（如 `202612141808`，
   `date +%Y%m%d%H%M` 生成）+ 各仓库版本（`git -C <repo> log -1 --format=%h`）+
   部署了什么 + 新功能/变更（给下次交接的人看）+ 验证结果 + 遗留问题。
3. 版本口径：**以 mini 本地 clone 的 main HEAD commit 为准**（部署=git pull 后的 HEAD），
   不是 GitHub 上的。
4. 流程照旧：os-hub 分支 + PR，用户合并。紧急部署可以先改 mini 本地、
   事后回填 PR（台账条目里注明「先斩后奏」）。
5. mini 上的 Claude Code 排障时：先对比「当前线上快照」与 `git log` 实际 HEAD，
   **不一致 = 有人没记账**，先补账再干活。
6. 部署指令与执行记录用**发布单**（`docs/releases/<YYYYMMDDHHMM>-<slug>.md`，
   机制见 deploy-mac-mini.md §12）：出单 → 执行 → 回填执行结果 → 回本文件记账，
   版本号互链。

## 历史条目（新在上）

| 最后部署时间戳 | **202612161917**（langfuse-otel v2 接线升级；服务层 20261214 基线 + 观测栈/账房在跑） |
| 部署版本 | 服务层 `20261214` · agent 层 `20261216` · 观测栈 `20261216` |
| os-hub | `2c1a0f1` |
| agent-crew | `80231e0`（军情处+作战处+讲武堂+账房+ask() 路由 + **langfuse v4 OTLP tracing**，已上 mini） |
| 账房（生活助理） | agent 层内进程（run-bills.sh，无新端口）；双 MCP：steward(stdio uv)+credi(HTTP 9005) |

## 202612141814 · agent 层上 mini 完成（军情处+作战处+ask()）+ 服务层发布
- 版本：os-hub `13adfcb` / agent-crew `4a76a0f` / src-feeds（#27/#29/#30 合并）/ src-we-mp-rss #1 / me-todo #33
- 干了什么：①agent 层落 mini：pi v1.10.0 二进制（GitHub release，ghfast.top 镜像）、trust.json、
  .pi/mcp.json（deputy/curator HTTP）、模型统一 zhipu/glm-5.3-flash（anthropic 兼容端点，
  ANTHROPIC_AUTH_TOKEN 经 launchctl setenv + 龙虾 gateway env file 注入）；②军情处心跳
  launchd（com.jzj.intel-heartbeat，30 分钟）上线并实测；③ask() MCP career-ask 挂龙虾
  （stdio，doctor probe ok）；④龙虾 OpenClaw 升级 2026.9.4→2026.12.10（Node 26.8.2→26.15.0，
  微信插件 2.4.9→2.4.10，飞书插件重装修复）；⑤服务层发布：6 PR 合并（os-hub#3、src-feeds
  #27/#29/#30、src-we-mp-rss#1、me-todo#33），11 镜像从 main 重建，override 精简到只剩 postgres。
- 新功能/变更（交接必读）：**agent-crew mini 与开发机对齐**（作战处 run-ops.sh 上线，ask-server
  路由晨报）；mini models.json 形态 = zhipu provider + `$ANTHROPIC_AUTH_TOKEN`（与开发机一致，
  旧 glm/openai 形态已备份 models.json.bak-glm-20261214）；检索索引重建出进程
  （SEARCH_PREVIEW_CHARS=1500），索引 53365 docs 持久化在 deploy/volumes/src-feeds/search_index/；
  判定积压 1 万+ 自动消化中（~99% 成功）。
- 验证：E2E E1-E7 全绿（E5/E6 已适配容器化）；run.sh/run-ops.sh「模型连通」冒烟通过；
  pi mcp list deputy 11/curator 12 tools connected；ask() doctor probe ok；全容器 healthy。
- 遗留：①MySQL 备份 cron 未建；②作战处 cron 入口（早点兵/晚复盘）未配 launchd——按 §11.5
  正式方案走龙虾 cron；③§11.4 预设问题待用户在 deputy 看板添加。


## 202612161348 · 202612160038-langfuse 观测栈上线（pi + 龙虾双埋点）
- 版本：os-hub `4a08bb8`（PR #13 + 本次 compose 修正）/ agent-crew `2fc1da9`（PR #10 tracing extension）
- 干了什么：Langfuse v4 自托管栈 6 容器上线；事业助理经 LANGFUSE_* env 走 ingestion 链路
  （traces 表见 name=intel）；龙虾经 diagnostics-otel 插件走 OTLP（见 openclaw.diagnostic.phase）；
  openclaw 升 2026.12.12；php-fpm（brew 服务，已停用确认）让出 9000。
- 新功能/变更（交接必读）：UI http://192.168.0.104:3000（账号 jzj@local.local，密码在
  deploy/langfuse/.env）；迁移桥 LANGFUSE_MIGRATION_V4_WRITE_MODE=dual（agent-crew 改 OTLP 后摘）；
  init key 五变量必须 compose 显式透传；**Docker Desktop 代理事故与镜像多源方案见发布单执行结果**。
- 验证：清单 1/2/4 全过；3 待用户微信「点兵」看 ops trace。
- 遗留：①验证 3 待用户；②Docker VM 内存 8GB 偏小（曾崩溃一次），建议调 12GB；③迁移桥待摘；
  ④e2e/run-dojo 可选补跑（上单遗留）。

<!-- 模板：
## 202612141808 · <一句话主题>
- 版本：os-hub <sha> / agent-crew <sha> / 其他仓库 <sha>
- 干了什么：
- 新功能/变更（下次交接的人需要知道的）：
- 验证：
- 遗留：
-->

## 202612141808 · glm-5.3-flash 统一模型配置（部署手册更新，未上 mini）
- 版本：os-hub `8b75271` / agent-crew `4a76a0f`
- 干了什么：agent 层模型统一智谱 glm-5.3-flash。实锤 pi 不认 `ANTHROPIC_BASE_URL`
  （直打官方 API 报 403），解法 = `~/.pi/agent/models.json` 注册 zhipu provider。
- 新功能/变更：agent-crew 新增**作战处**（点兵/复盘两 loop）+ 晨报拼接（军情早报+点兵
  一次 ask() 返回）；run.sh/run-ops.sh 默认 `--provider zhipu --model glm-5.3-flash`。
- 验证：开发机 e2e O1–O7 全绿（15 断言，glm 默认配置）；军情处 E1–E7 此前已绿。
- 遗留：~~mini 尚未部署 agent 层~~ **已完成（见下方新条目）**。

## 202612130900 · 服务层 compose 一键化上线（首次部署，时间回填为约值）
- 版本：os-hub `docs/intel-agent-mini` 合并前主线 / 服务层首次全量
- 干了什么：全部应用进 docker-compose（jzj-mysql 8.4 四库合一 + jzj-postgres 17、
  deputy/src-feeds/src-bills-mcp 容器化，数据落宿主机 `~/data/`）；
  龙虾（OpenClaw）与数据库原样留宿主机。
- 新功能/变更：`~/data/mysql`、`~/data/postgres`、override（postgres 容器、9005 暴露）；
  feed_curator_v2 为真实生产库（同名无 v2 是 2026-09 停更 legacy）。
- 验证：本机实测回填，服务层全绿（deploy-mac-mini.md 头部三处差异以此为准）。
- 遗留：无。

## 202612141000 · feed-curator 判定管线事故与修复（服务层热修，时间回填为约值）
- 版本：src-feeds #29 + os-hub compose 同步
- 干了什么：判定管线 401 全挂（旧 DeepSeek key 失效 + LLMClient 硬编码）→
  LLM 供应商环境变量化（`LLM_API_KEY/LLM_BASE_URL/LLM_MODEL/LLM_DISABLE_THINKING`），
  切智谱 glm-5.3-flash + 禁思考（推理型模型防 JSON 截断烧光预算）。
- 新功能/变更：判定管线可换供应商；mini 容器已配（ops.md §7）。
- 验证：容器内实测判定返回结构正确；**全量判定（1.5 万篇）未跑**，等 key 生效配置后
  `POST :9003/api/analyze/run`。
- 遗留：判定数据全缺 → 军情处只有关键词召回（含星级/领域过滤功能未生效）。
