# 部署台账（mac-mini 线上）

> 用途：mac-mini 运维窗口的 Claude Code **先读这个文件再干活**——顶部快照告诉你
> 线上现在是什么版本、最近变了什么；历史条目告诉你怎么走到这一步的。
> 手册本体：`docs/deploy-mac-mini.md`；运行手册：`docs/ops.md`。

## 当前线上快照

> **每次部署完成后更新本节 + 追加一条历史**（规矩见下）。

| 项 | 值 |
|---|---|
| 最后部署时间戳 | **202612161501**（账房上 mini；服务层 20261214 基线 + langfuse 观测栈在跑） |
| 部署版本 | 服务层 `20261214` · agent 层 `20261216` · 观测栈 `20261216` |
| os-hub | `43aa361` |
| agent-crew | `f1bce09`（军情处+作战处+讲武堂+**账房**+ask() 路由，已上 mini） |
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

## 202612161501 · 账房（生活助理记账）上 mini（发布单 202612161252-bills）
- 版本：os-hub `43aa361` / agent-crew `f1bce09`（agent-crew#12 账房 v1，e2e L1–L13 全绿）
- 干了什么：按发布单执行。agent-crew 拉新（本地未提交 tweak 先 stash 留档）；.pi/mcp.json
  加 steward（stdio uv）+ credi；冒烟两问全绿；career 三 run 脚本反向排除核验；gateway 重启 +
  doctor probe ok。三处本机适配：①steward finance 后端注入 STEWARD_CREDI_URL=9005（默认
  stdio 拉本地 src-bills 会因无 node_modules 即死）；②credi 用 HTTP 9005 替代发布单的 stdio
  （mini 上 src-bills 本就容器化，11 工具实测一致）；③BILLS_API_BASE 经 gateway env wrapper
  指 8913（脚本默认 3000 是开发机口径）。src-bills/.env 已补（容器 env 提取，600 权限）。
- 验证：「查账」回真实账期口径（招行 0094 新账期 0 元）；「记一笔」回「已记」且 steward.db
  events id=1 落库；22 容器全绿，8913/8901 均 200。月报 PDF 走系统 Chrome（playwright 未装）。
- 遗留：①微信侧三项（查账/点兵回归/记一笔+看板）待用户触发；②cron 三条（日报/周盘点/月账单）
  未配；③stash@{0} 本地 tweak 待定夺；④执行中途 Docker Desktop 第二次整体退出（已重启恢复，
  记 ops.md §8，VM 内存 12GB 待调）。


## 202612160040 · 配置窗口：CLAUDE-mini 上机 + 龙虾硬规矩注入 + 台账补账
- 版本：os-hub `6ab360c` / agent-crew `79e6097`
- 干了什么：①`deploy/CLAUDE-mini.md` 安装为 `~/.claude/CLAUDE.md`（mini 此前无全局 CLAUDE.md，按模板直接落）；②`deploy/lobster-rules.md` 四条硬规矩注入龙虾 SOUL（发现 SOUL 已有同名段落「2026-12-16 注入」，核对与真源一致后回填验证）；③台账补账：os-hub/agent-crew HEAD 前进至 PR#9（dojo-loops-v1）/PR#11（docs reorg）合并态，此前未记账；④作战处/荐文 cron 三连上线（点兵 08:30/荐文 12:30/复盘 21:45，12-14 晚创建，见前条遗留②的正式落地）。
- 验证：龙虾当场复述硬规矩第 1 条（数据不出家门）✓；CLAUDE-mini 内容与仓库真源一致 ✓；cron 三任务 delivery/时区配置核对通过（announce→openclaw-weixin，Asia/Shanghai）✓。
- 遗留：①讲武堂 dojo loops 已随 agent-crew 同步 mini，未跑冒烟、未排 cron；②src-feeds 采集管道指向空库 feed_curator（语料在 feed_curator_v2，54,034 docs/39 pipes 实测在库），①快修/②完整迁口径等用户拍板；③MySQL 备份 cron 仍未建（沿 202612141814 条遗留）。

## 202612160035 · 注入层落地：CLAUDE-mini 上机 + 龙虾 SOUL 硬规矩
- 版本：os-hub `6ab360c`（PR #11 注入层文件）/ agent-crew `79e6097`（无变化）
- 干了什么：①`os-hub/deploy/CLAUDE-mini.md` 并入 `~/.claude/CLAUDE.md`（原不存在，按模板
  副本形态落，含真源说明）；②`os-hub/deploy/lobster-rules.md` 4 条硬规矩追加进龙虾
  `~/.openclaw/workspace/SOUL.md`（原文件备份 SOUL.md.bak-20261216）。
- 新功能/变更：mini 运维 AI 与龙虾现在都受同一套规矩约束（数据不出家门/读规范/发布单/口令）。
- 验证：经 gateway `openclaw agent` 考题实测——龙虾正确复述 4 条及第 3 条全文；SOUL 追加段落
  已确认落盘。
- 遗留：无。

## 202612152332 · 202612152053-dojo 讲武堂上线
- 版本：agent-crew `79e6097`（PR #9）/ os-hub `2912ed0`（发布单机制 §13 + §12 + 发布单回填）
- 干了什么：讲武堂（学习）第三处上线——备课/授课两 loop + 语料预算闸；ask() 路由升级三处
  （晨报 > 作战 > 讲武堂 > 军情默认）；career-ask 重连（doctor probe ok）。
- 新功能/变更：微信新增「今天上课/想学 X/出大纲/懂了」学习玩法；**红线：自评走门禁，
  用户未亲口确认不得出现 learned 提议**。发现 mini deputy 已有 4 个学习主题（开发机侧建），
  冒烟直接进选课形态（发布单假设 mini 数据为空，偏差已回填发布单）。
- 验证：③ 冒烟通过；④ probe ok；⑤ 微信五步待用户；e2e run-dojo.sh 未跑（可选）。
- 遗留：⑤ 用户微信五步验证；⑥ e2e 可选补跑； deputies 学习数据以 deputy 为真源保留。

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
