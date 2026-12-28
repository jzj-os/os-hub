# 部署台账（mac-mini 线上）

> 用途：mac-mini 运维窗口的 Claude Code **先读这个文件再干活**——顶部快照告诉你
> 线上现在是什么版本、最近变了什么；历史条目告诉你怎么走到这一步的。
> 手册本体：`docs/deploy-mac-mini.md`；运行手册：`docs/ops.md`。

## 当前线上快照

> **每次部署完成后更新本节 + 追加一条历史**（规矩见下）。

| 项 | 值 |
|---|---|
| 最后部署时间戳 | **202612261653**（龙虾 Ark runtime auth profile 修复；无代码部署/无重启） |
| 部署版本 | 服务层 `20261214` · agent 层 `20261224` · 观测栈 `20261216` |
| os-hub | main `f28d27c`；202612281825 执行结果回填于 `docs/202612281825-release-result`（PR 待合并） |
| LLM 供应商 | **火山云 Ark Kimi-K3.2-Flash**（2026-12-24 起，智谱 GLM key 已废）：pi=anthropic 兼容端点 `/api/plan`（`~/.pi/agent/models.json`，volcano provider）；龙虾+src-feeds=OpenAI 兼容端点 `/api/plan/v3`（openclaw.json ark provider / deploy `.env` / **agent 级 `~/.openclaw/agents/main/agent/models.json` 也必须同步，否则遮蔽全局配置**；OpenClaw 2026.12.12 还需用 `openclaw models status` 核对 **runtime effective auth profile == models.json**（SQLite profile 优先，2026-12-26 实踩））；key 只在本地配置文件，不进 git；**launchctl env 与 `~/.openclaw/service-env/*.env` 不得残留旧供应商 ANTHROPIC_AUTH_TOKEN**（会被当全局凭据注入模型请求）。**Kimi 上下文 256k**，微信主会话超限时 `openclaw sessions compact <key> --max-lines N` 机械截断 |
| agent-crew | mini main `2348fe3`（含 #31 查待办、#32 火山云切换、#34 军情日报）；**202612281825 在 V4 失败，未重启 gateway，未判定上线**；回滚 PR #35 待合并，合并前新版人设/规程仍在 main checkout，需按单尽快回滚并重载。既有军情处+作战处+讲武堂+账房+记录处+Verify 闸+事件总线/巡检+晨报三段+场景补齐+M2/M3+ask() 路由+v4 OTLP tracing |
| Verify 闸 | agent 层内（verify-gate.ts，仅账房三 skill）；失败事件 data/verify-failed.jsonl |
| 事件总线 | agent 层内（data/events.db，EVENT_BUS_DB 可覆盖）；「巡检」口令秒回不进 LLM |
| 记录处（生活助理 M1） | agent 层内进程（run-life.sh）；anchor=me-mind stdio（ANCHOR_DB 指 deploy/volumes 真库） |
| 账房（生活助理） | agent 层内进程（run-bills.sh，无新端口）；双 MCP：steward(stdio uv)+credi(HTTP 9005) |
| Langfuse 项目 | **personal-os**（2026-12-17 由 career 更名，org-personal-os / proj-career 不变） |
| me-todo（deputy） | 容器，镜像随 compose（代码在 me-todo 仓库） |
| src-feeds | 容器 `jzj-src-feeds`，LLM=火山云 Kimi-K3.2-Flash（`thinking:{type:disabled}` 火山云接受，已实测）；检索索引出进程重建 |
| 健康状态 | 服务层全绿；agent 层 E1-E7+O 冒烟全绿（20261214 实测） |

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

## 202612281839 · 202612281825-intel-daily 上线失败（V4）+ 回滚 PR 待合并
- 版本：os-hub 发布前 main `ed7010b` → 发布后 `f28d27c`；agent-crew `e78bf01` → `2348fe3`。#34/#62 与历史 #32/#60 均已合并；两仓最终 main 干净且 HEAD == origin/main。
- 干了什么：经用户授权将两个未跟踪文件原样移至本机备份后切回 main、SSH 快进拉取；发布前无活跃心跳/晨报。未改库表、容器、MCP、模型或 cron。
- 验证：V1 ✅；V2 语法 + 7 条路由 PASS；V3 晨报 11 断言全绿；**V4 ❌**。E10 首次因测试默认旧 `zhipu/glm` 失败，按单以 `CAREER_MODEL_ARGS=--provider volcano --model Kimi-K3.2-Flash` 重跑后模型生成两题及直链，但新增段含「相对试点计划的实测增量」，触发禁止旧计划进入新增段的断言，未输出 `E10 PASS`。V5 未执行、V6 待观察；**未重启 gateway，本单未上线**。
- 回滚：按单对 #34 merge `1c682b1` 做 `git revert -m 1`，回滚提交 `4c10e40`，已开 **agent-crew PR #35**；mini 已切回 main `2348fe3`，回滚尚未生效，待用户合并后同步 main、重载 gateway 并核对原晨报三段和记账日报。
- 遗留：①用户合并 #35 后完成回滚验证；②后续修复测试默认 provider 与 E10 断言语义，再出新单；③V5/V6 不补勾；④前置文件备份在 `~/data/backups/release-202612281825-preflight-20261228-183621/`。

## 202612261653 · 龙虾 Ark 实际生效 auth profile 修复（用户直接指令排障，无发布单）
- 版本：OpenClaw `2026.12.12`；无代码部署、无容器变更、无 gateway 重启。
- 现象与根因：微信默认模型请求连续 401 并报「Couldn't sign in to the AI service」。全局与 agent 级 models.json 的 Ark key 相同且直连实测 200，但 `openclaw models status` 显示 runtime **effective `ark:default` profile 与 models.json 不一致**——2026.12.12 的本地 SQLite auth profile 优先于文件配置，旧 key 仍在实际链路生效。
- 处置：备份 `openclaw.json`、agent models.json 与两个 SQLite（本地 `~/.openclaw/backups/ark-auth-fix-20261226-165118/`）；通过 OpenClaw CLI `models auth paste-api-key --provider ark --profile-id ark:default` 在线写入已验证 key，未手改 DB。
- 验证：effective profile 与 models.json 重新一致；对刚才 401 的原微信会话执行默认模型复测（不显式 `--model`、不投递消息）回复「正常」；gateway 健康，无需重启。
- 额外：`models auth activate ark:default` 因 offline-only 被在线 gateway 拒绝，无本地修改；该步骤不是本次修复生效条件。详细教训记 ops.md §8。
- 遗留：无；后续换 key 必须同时核对 runtime effective profile，不能只看两层 models.json。

## 202612241335 · LLM 供应商切换：智谱 GLM → 火山云 Ark Kimi-K3.2-Flash（用户直接指令，无发布单，补账口径）
- 版本：agent-crew mini 本地 main `e78bf01`（PR agent-crew#32 待合并，先斩后奏）/ os-hub `d6b27d7`
- 干了什么：GLM key 作废前全面切火山云 Ark（model=Kimi-K3.2-Flash）。**此前已由用户/另一会话完成**：
  deploy `.env`（LLM_* 三项+src-feeds 容器重启）、`~/.pi/agent/models.json`（volcano provider，
  anthropic 端点 `/api/plan`，字面量 key，备份 models.json.bak-glm-20261224）、run.sh/run-ops.sh
  （commit 2d6ce84，本地未推）。**本次补齐**：①run-dojo.sh/run-life.sh 补切（2d6ce84 漏改，
  commit e78bf01）；②龙虾 openclaw.json：ark provider 换新 key + 端点 `/api/plan/v3` +
  Kimi-K3.2-Flash，default primary `glm/glm-5.3-flash`→`ark/Kimi-K3.2-Flash`，**glm provider
  整块删除**（备份 openclaw.json.bak-glm-20261224；bailian 托管的 glm-5/glm-4.7 条目走阿里
  key，非智谱，未动）+ gateway restart；③PR agent-crew#32 收拢 fca04b6（荐文 doc:id 格式，
  用户 12-22 提交）+ 2d6ce84 + e78bf01。
- 验证：ark OpenAI 端点直连 200，`thinking:{type:disabled}` 被接受、reasoning_tokens=0
  （src-feeds 载荷形态无虞）；career ask（pi→anthropic 端点）/ life run-life.sh（查账带来源）/
  dojo 菜单 / 龙虾 openclaw agent（新会话）四路冒烟全过；src-feeds 容器 env 核实=ark/Kimi。
- 注意：**Kimi 上下文 256k（glm-5.3-flash 是 1M）**——切换当天微信主会话即撞
  Context overflow（45 万 tokens > 256k），处置实录见下。
- 龙虾切换当天排障（13:35–14:05）：①微信主会话 450k tokens 超限 → LLM 摘要压缩因会话仍钉
  死 glm（GLM key 已废）401 失败 → 改 `openclaw sessions compact <key> --max-lines 120`
  机械截断（不调 LLM）→ 2.6 万 tokens；②「默认解析报 Provider ark auth issue、显式
  --model 反而成功」根因：**agent 级 store `~/.openclaw/agents/main/agent/models.json` 里
  残留陈旧 ark 条目（旧 key `/api/coding/v3` deepseek-v4-flash）遮蔽全局 openclaw.json**
  → 同步改为新 key + `/api/plan/v3` + Kimi（备份 models.json.bak-glm-20261224）+ gateway
  restart；③真会话切模型用 `openclaw agent --session-key <完整 key> --model ark/Kimi-K3.2-Flash`
  （`--session-id` 会误开 `explicit:` 新会话，不落到真会话——排障时实踩）。复验：微信主会话
  默认解析回复 `ark/Kimi-K3.2-Flash` ✓、25971 tokens ✓。
- 遗留：PR agent-crew#32 待用户合并（合并后 mini pull 对齐，os-hub #31「查待办」一并进来）；
  `agent:main:main` 会话仍记 glm 元数据（下次使用时按 config 默认走 Kimi，如报错 /reset 即可）。
- 晚间追加（19:35–19:55）：微信真实流量仍报「Couldn't sign in to the AI service」——根因
  **GLM 时代手工 `launchctl setenv ANTHROPIC_AUTH_TOKEN`（旧 GLM key）残留**：①launchd 用户
  环境（已 `launchctl unsetenv` 清除，无任何自启机制重设）；②**`~/.openclaw/service-env/
  ai.openclaw.gateway.env`**（openclaw gateway install 时对 launchctl env 的快照，警告
  「Do not edit while installed」——删除该行 + gateway restart，备份 .bak-glm-20261224）。
  网关进程环境核对干净后，微信会话端到端复测 ✓（自报 ark/Kimi-K3.2-Flash）。**教训：
  ANTHROPIC_AUTH_TOKEN 环境变量会被 openclaw 当作全局操作者凭据注入模型请求，供应商换血时
  必须查三层：launchctl getenv / service-env 快照 / openclaw.json + agent 级 models.json**。

## 202612200148 · M2/M3 周复盘与目标循环上 mini + 全轮验收夜修复（发布单 202612192230）
- 版本：agent-crew main `a8850e7`（PR #28/#29）/ os-hub `68521ab`（PR #56/#57）；
  mini 本地另跑修复分支 `fix/acceptance-2026122001`（PR agent-crew#30 待合并，先斩后奏）
- 干了什么：①life-weekly 生活周交数 skill + 事业周对账周窗口 + 路由（周复盘/复盘一周，
  均拦在每日组合链前）+ 点兵 OKR 对账行；②龙虾 SOUL 重贴（4 硬规矩 + §5 周复盘/§6 定目标
  /§7 激活触发），后追加 §5.2 三节硬性自查；③career 侧 .pi/mcp.json 挂 goals stdio
  （COMPASS_DB 锚定 volumes 真库；龙虾侧 compass HTTP 8902 本就有）；④me-goals OpenSpec
  提案未批（V8 check-in 落笔不可用，消费方降级口径齐）；⑤上线后全轮验收（核心集 12 条）
  + 当晚修复。
- 验证：V1–V7 全过（V8 待批另单）；龙虾「周复盘」全编排实录（取数三口→成文五节齐→
  落档 lobster-weekly #6）；SOUL 复述核对 ✓。验收报告
  `docs/acceptance/reports/202612200101/`：12 条 11✅1❌ → 修复后复验全绿（records
  34/34、ops 15/15、MB/LR 双绿、上课正文完整）。
- 验收夜修复（PR agent-crew#30）：①UTC 日期 bug（patrol/life-review/morning-brief 用
  toISOString 算今天，本地 0–8 点错一天——与晨报 occurred_at 同族，教训统一：**本地窗口
  一律 local-date.mjs，不碰 toISOString**）；②dojo-class 输出丢正文（存档有正文回复没有，
  SKILL §4.5 硬契约）；③run-ops O3 sabotage 对 URL 型 MCP 空操作（假失败）。
- 额外事故：**套件隔离被 mini .pi/mcp.json 硬编码路径覆盖 → 测试数据两批写进真库**
  （steward events 8 行 + anchor c5/c6/i1/i2/w1/w2）——已先备份后删除（备份在验收产物
  10-pollution-backup.txt），mcp.json 改 `${VAR:-真库}` 两态兼容。教训：**隔离类套件与
  本地 mcp.json 的环境语义必须兼容（env 优先 + 默认真库），改 mcp.json 时想到 e2e**。
- 遗留：①龙虾 cron「周复盘」周日 21:00 待用户配；②me-goals OpenSpec 待用户批（批准后
  check-in 落笔另单）；③微信推送路径待 cron 配好后自然验证；④agent-crew#30 合并后
  mini pull 对齐 main；⑤lesson_notes #13–#16 为验收期重复授课存档（k91 未 learned），
  留存可清理。

## 202612192149 · 场景补齐（生活复盘/复盘组合链/解析订阅/账单分类）+ 验收轮 skill（发布单 202612192129）
- 版本：agent-crew `a8850e7`（PR #26/#27）/ os-hub `a9464ad`（PR #52/#53/#54）
- 干了什么：①路由词补齐（盘一下/财务分析/生活复盘/解析/订阅，生活复盘先拦防被「复盘」吸走）；
  ②生活复盘纯脚本 life-review.mjs（当天打卡/运动/饮食/体重/随手账，心情冲动只报条数）；
  ③复盘扩事业+生活两段组合链；④新 skill ×3（intel-analyze-link/intel-subscribe-link/bills-classify）
  + acceptance 验收轮 skill 装入 ~/.claude/skills/；⑤morning-brief.mjs `date(occurred_at)`
  UTC 时区潜伏 bug 修复（substr 本地前缀）；⑥验收基准核心集 12 条定稿。
- 验证：V1–V10 全过——MB 11+LR 14 断言双全绿；生活复盘秒回零原文；复盘两段
  （事业对账+【生活复盘】）；解析 Wikipedia 403 如实报 + markdown.com.cn 成功入库判定在跑；
  订阅真建管道 43（阮一峰 RSS，30min，首拉 3 篇，DB 核对 enabled）；账单分类「账本干净」
  不动库；巡检基准 #1 0.7s 秒回（验收轮就绪）；晨报三段/点兵/记账日报无回归。
  HEAD == origin/main 已核对（两仓）。发布单回填 PR 待合并。
- 额外：①发布单 node -e 内联冒烟**第四单**括号不平衡（等价 stdio 脚本通过）；②
  `openclaw mcp doctor --probe` 与运行中 gateway 抢状态（offline-only），改等价在线核对；
  ③新规程缺口：archive.py CHECK 约束只认 report|recommend|standup|retro，`analyze-link`
  正式档落不进（agent 如实报，转开发）；④Wikipedia 403 反爬（curator UA 缺口，开发拍板）。
- 遗留：①订阅管道 43 真建（保留或删由用户定）；②「都按建议来」确认落库路径待用户微信实测
  （本轮 pending=0 无清单可演）；③时区修复回归待明早晨报复点；④⑤⑥见上额外项开发侧。

## 202612190050 · 荐文/推荐接口挂 根因修复 + Docker 看门狗（发布单 202612190050，hotfix）
- 版本：os-hub 本单 + deploy/docker-watchdog.sh；DB DDL 在 mini 本地（真源 migration 待
  开发补 PR）
- 根因：荐文调 recommend_articles → analysis 表 1456 万行 `GROUP BY doc_id MAX(id)`
  无覆盖索引，全扫 1200 万行实测 >300s，MCP 60s 必超时——「一直挂，越来越挂」；
  叠加 Docker daemon 第 4 次崩溃后 src-feeds 新「启动后冻死」模式（零日志 4h）。
- 干了什么：①在线 DDL 加 idx_analysis_doc_status_id(doc_id,status,id)；②重启 src-feeds
  清冻死态；③看门狗上线（60s：daemon 掉→open -a Docker；src-feeds 连续 2 次 unhealthy
  →restart），部署副本 ~/data/bin/，launchd com.jzj.docker-watchdog。
- 验证：EXPLAIN「Using index for group-by」；SQL >300s→6.55s；recommend_articles 返回
  3 篇真实 5★ 文（18s）；search_docs 2.9s；agent 荐文链 29.3s 无降级话术（无可荐=去重
  如实出口）；看门狗运行中并已真实抓到一次 daemon 瞬断。
- 遗留：①开发侧：src-feeds migration 补索引 + 查询改写评估 + 启动冻死根因；②VM 12GB
  用户手工；③看门狗 docker info 无超时待下一版；④com.jzj.docker-watchdog plist 未入 git
  （文本已附发布单/真源目录说明）。


## 202612182051 · 账务分析口令上 mini + 日报 cron 改 13:00 指引（发布单 202612182041）
- 版本：os-hub `595efce`（PR #47/#48）/ agent-crew `583becb`（PR #25）
- 干了什么：①「账务分析」口令上线——bills-analysis 六段全景只读规程（总支出环比/分类
  占比/趋势/订阅/大额/预算，随手账独立不混算，零写路径），LIFE_RE 加窄词 账务分析|花哪|
  花在哪儿；②cron 08:45→13:00 指引已入 usage.md（cron 本体待用户改）。
- 验证：首跑遇 Docker daemon 第三崩（credi 断连六段暂缺，降级话术合规）→ 恢复后重跑
  ASK-ANALYSIS-OK，六段全有货（150.57 元/环比 −98.5%/订阅 8 项 495.62 等），写路径措辞 0。
- 额外：Docker daemon 2026-12-18 当天第二次退出（史上第三次）——VM 12GB 应办；
  建议加 daemon 看门狗（待用户点头）。发布单 node -e 模板括号不平衡连续第三单。
- 遗留：①微信「账务分析 外卖」「帮我分析一下这篇研报」及查账/日报复点待用户；②cron 13:00
  用户手工改；③看门狗方案待用户拍板。

## 202612181708 · 晨报第三段「生活速览」上 mini（发布单 202612181654）
- 版本：os-hub `fc29215`（PR #44）/ agent-crew `7a57731`（PR #23 设计 + #24 实现）
- 干了什么：晨报组合链追加第三段「生活速览」——morning-brief.mjs 纯脚本（patrol 同款，
  D6 修订版取库口径）取 steward/anchor 真库：昨日支出、预算已用、本周运动、最新体重、
  断档、到期冲动（仅条数，原文零输出）；ask-server MORNING_RE 分支 spawn 拼接，30s 超时
  → 占位降级不判整链失败。gateway 重启。
- 验证：e2e MB1–MB5 全绿（11 断言）；ask 真实链路 3.0 分钟三段齐（ASK-MORNING-3SEG-OK）；
  速览真数据（体重 93.1kg/-0.7）；隐私红线 ✓。
- 额外：**src-feeds/curator 挂起再现并排障**——容器 Up 7h unhealthy（凌晨 Docker 重启后）、
  9003 MCP 挂、GLM 判定 400；`docker restart` 后 healthy、9003=200；晨报荐文降级即由它触发，
  「降级不判整链失败」设计首次实战验证（GLM 400 复发情况待观察）。发布单 node -e 模板
  括号不平衡连续第二单出现（勘误记回填，建议改仓库内脚本文件）。
- 遗留：①微信「点兵」「记账日报」复点 + 晨报 cron 待用户（配好自动含三段）；②GLM 400
  与 curator 长稳待观察。


## 202612180934 · patrol-d6-v2（遮蔽告警 + 注入层规矩同步）上 mini（发布单 202612180849）
- 版本：os-hub `36effd0`（PR #30 等文档批）/ agent-crew `da7d680`（PR #21 volumes 优先 + #20/#22 规矩）
- 干了什么：①patrol resolveDb 二修（env → deploy/volumes 真源 → 兄弟 data/，兄弟命中而
  volumes 缺真库时 stderr 遮蔽告警）随 pull 生效，gateway 重启；②「发布只从 main」规矩
  cp 进 ~/.claude/CLAUDE.md；③release 技能首次实战（找单→核 main→执行→校验→回填→PR 全流程）。
- 验证：V1 resolveDb=3 ✓；V2 CLAUDE.md 规矩=1 ✓；V3 CLI+ask 双跑秒回（905ms）无遮蔽警告 ✓；
  V4 记账日报等价冒烟正常（真实 98.17 元/6 笔，闸静默）✓；V5 HEAD==origin/main 已核对 ✓。
- 遗留：①微信「巡检」「记账日报」两条归用户复点；②发布单步骤③ node -e 脚本括号不平衡
  （勘误已记发布单回填，等价脚本在）；③巡检 cron 仍待用户。


## 202612180043 · 巡检库路径修复补丁（patrol-d6-hotfix，发布单 202612171123）
- 版本：os-hub `18f88ed`（PR #28/#29/#30）/ agent-crew `3a02b02`（PR #19：patrol 库路径
  deploy/volumes 自动探测 + ANCHOR_DB/STEWARD_DB env 覆盖）
- 干了什么：按补丁单做「证真」验证——种探针（冲动到期 / 预算超支）看巡检报不报。
  **首测抓到环境暗雷**：残留的空游离库 me-mind/data/anchor.db（记录处冒烟产物）按 D6
  「兄弟优先」顺序 shadowing 真库 → patrol 静默跳过。确认空壳后删除，重测全过。
  详细复盘记 ops.md §8 + 发布单回填「额外发现」。
- 验证：A=ask() 巡检 1.2s 秒回；B1=冲动提醒出现且原文零泄漏；B2=预算已用 200% 提醒出现；
  B3=清理后恢复「巡检无事」；C1 日报正常闸静默；C2 三连巡检不重复；C3 CLI 0.15s 与
  ask 版一致。探针清理 count 双查 = 0。
- 遗留：①微信真机复点「巡检」一条（同代码路径，属最终确认）；②报开发者：resolveDb
  建议 volumes 优先或非空校验（游离文件会静默遮蔽真库）；③巡检 cron 仍待用户配置。


## 202612180041 · 台账修复（开发侧）：12 条历史条目正文恢复
- 版本：os-hub main（无部署，纯文档修复）
- 干了什么：12-17 深夜 #23 冲突解决时，开发侧自写的条目抽取正则有 bug（每行只消费一个字符），把全部历史条目截断成「标题 + 横杠」。本次扫 main 全量 102 个提交按同 key 取最长版本恢复 12 条正文（含 202612160040 的 cron 三连记录），时间序「新在上」重排。教训：台账是唯一交接真源，程序化改写后必须 diff 抽查正文，不能只看条目数。
- 验证：202612160040 正文（含点兵 08:30/荐文 12:30/复盘 21:45 cron 记录）已回；总长 5130→11303 字节。
- 遗留：无。



## 202612171106 · Verify 验收返工闸上 mini（发布单 202612170104，批量执行）
- 版本：os-hub `78c9e9f`（PR #24/#26）/ agent-crew `69401f4`（PR #17 + #16 随批修复）
- 干了什么：账房三 skill（daily/weekly/monthly）挂 verify-gate.ts 机械验收——缺落档/缺取数
  注入隐藏消息返工一次，再不过如实交代并追加 verify-failed.jsonl（不含业务数据）；
  FAULT_ARCHIVE 故障钩子确认未设（生产永不生效）。
- 验证：「记账日报」闸静默+正常日报+落档；verify-failed.jsonl 不存在；闸只对 life 生效
  （career 无 verify 字段不挂，行为零变化）。
- 遗留：微信侧（周盘点/称重回归）待用户；jsonl 观察项（出现事件=loop 反复漏步骤）。


## 202612170033 · 记录处（生活助理 M1）上 mini + Langfuse 项目更名 personal-os（发布单 202612170016）
- 版本：os-hub `14dd4b9`（PR #21/#22）/ agent-crew `868635f`（PR #15）/ me-mind `7e80402`
- 干了什么：①记录处上线：run-life.sh 统一入口（账房 5 skill + life-records），anchor
  （me-mind stdio）新挂 .pi/mcp.json，RECORD_RE 路由（账房>记录处>军情），career 三脚本
  反向排除 anchor；②**修复 stdio DB 分叉**：steward/anchor 启动显式注入 STEWARD_DB/ANCHOR_DB
  指 deploy/volumes 真库（默认 cwd 相对路径会写游离库，看板看不到，详记 ops.md §8）；
  ③发现本地未推送 hotfix（bash-3.2 TRACE_ARGS 崩溃）→ 分支 fix/trace-args-bash32 +
  agent-crew#16；④Langfuse 项目 career→personal-os（DB 改 + .env 同步，备份留
  deploy/langfuse/.backups/）。
- 验证：冒烟四问全绿（跑步/辞职冲动 24h 框架/查周/打卡反问）；修正后 impulse 与 workout
  实测落真库；隐私红线 ✓（心绪类无 trace、运动类 trace=life、D4 unset 源码核验）；
  22 容器全绿；gateway probe ok。
- 遗留：①微信侧验证（体重/记一笔回归/点兵上课回归/心绪隐私）待用户；②agent-crew#16
  待合并（run.sh/run-ops.sh 仍带 TRACE_ARGS bug）；③cron 未配。


## 202612161917 · langfuse-otel v2 接线升级（v4 OTLP 迁移 + 账房挂 trace）（发布单 202612161910）
- 版本：os-hub `2c1a0f1`（PR #18/#19）/ agent-crew `80231e0`（PR #13）
- 干了什么：pi tracing extension 从旧 `/api/public/ingestion` 迁到 v4 OTLP
  （手拼 OTLP JSON 直发 `/api/public/otel/v1/traces`，仍零依赖 fire-and-forget）；
  run-bills.sh 改为设 LANGFUSE_HOST 才挂 trace（D7：默认不观测），trace 名自动 `bills`。
  launchctl 四变量（LANGFUSE_*/CAREER_ENV）沿用前单注入未动；栈零变更、openclaw.json 未动。
- 验证：冒烟两问全绿且观测零污染；API 核验 name=bills 新 trace 含 GENERATION
  glm-5.3-flash token 2091/382 + credi/steward 工具 span，name=intel 增至 14 条；
  OTLP 端点无挂起（0.14s 401）；16 业务容器全绿，8901/8899 ok；gateway probe ok。
- 遗留：①微信「点兵」回归（清单 2）待用户；②PR #16/#17（langfuse/bills 台账）尚未合并，
  本条与它们在 deploy-log 同段，按 9→12→16→17→本 PR 顺序合并可减少冲突。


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


## 202612141808 · glm-5.3-flash 统一模型配置（部署手册更新，未上 mini）
- 版本：os-hub `8b75271` / agent-crew `4a76a0f`
- 干了什么：agent 层模型统一智谱 glm-5.3-flash。实锤 pi 不认 `ANTHROPIC_BASE_URL`
  （直打官方 API 报 403），解法 = `~/.pi/agent/models.json` 注册 zhipu provider。
- 新功能/变更：agent-crew 新增**作战处**（点兵/复盘两 loop）+ 晨报拼接（军情早报+点兵
  一次 ask() 返回）；run.sh/run-ops.sh 默认 `--provider zhipu --model glm-5.3-flash`。
- 验证：开发机 e2e O1–O7 全绿（15 断言，glm 默认配置）；军情处 E1–E7 此前已绿。
- 遗留：**mini 尚未部署 agent 层**——按 deploy-mac-mini.md §11.2 执行（注意 ② models.json
  与 ANTHROPIC_AUTH_TOKEN）；mini 上配好后把本条遗留改为已完成并记新条目。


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


<!-- 模板：