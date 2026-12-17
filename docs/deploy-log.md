# 部署台账（mac-mini 线上）

> 用途：mac-mini 运维窗口的 Claude Code **先读这个文件再干活**——顶部快照告诉你
> 线上现在是什么版本、最近变了什么；历史条目告诉你怎么走到这一步的。
> 手册本体：`docs/deploy-mac-mini.md`；运行手册：`docs/ops.md`。

## 当前线上快照

> **每次部署完成后更新本节 + 追加一条历史**（规矩见下）。

| 项 | 值 |
|---|---|
| 最后部署时间戳 | **202612180043**（巡检库路径修复补丁 patrol-d6-hotfix） |
| 部署版本 | 服务层 `20261214` · agent 层 `20261217` · 观测栈 `20261216` |
| os-hub | `18f88ed` |
| agent-crew | `3a02b02`（军情处+作战处+讲武堂+账房+记录处+Verify 闸+事件总线/巡检（**库路径已锚 volumes**）+ask() 路由 + v4 OTLP tracing，已上 mini） |
| Verify 闸 | agent 层内（verify-gate.ts，仅账房三 skill）；失败事件 data/verify-failed.jsonl |
| 事件总线 | agent 层内（data/events.db，EVENT_BUS_DB 可覆盖）；「巡检」口令秒回不进 LLM |
| 记录处（生活助理 M1） | agent 层内进程（run-life.sh）；anchor=me-mind stdio（ANCHOR_DB 指 deploy/volumes 真库） |
| 账房（生活助理） | agent 层内进程（run-bills.sh，无新端口）；双 MCP：steward(stdio uv)+credi(HTTP 9005) |
| Langfuse 项目 | **personal-os**（2026-12-17 由 career 更名，org-personal-os / proj-career 不变） |
| me-todo（deputy） | 容器，镜像随 compose（代码在 me-todo 仓库） |
| src-feeds | 容器 `jzj-src-feeds`，LLM=智谱 glm-5.3-flash（禁思考）；检索索引出进程重建 |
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


## 202612171106 · Verify 验收返工闸上 mini（发布单 202612170104，批量执行）
- 版本：os-hub `78c9e9f`（PR #24/#26）/ agent-crew `69401f4`（PR #17 + #16 随批修复）
- 干了什么：账房三 skill（daily/weekly/monthly）挂 verify-gate.ts 机械验收——缺落档/缺取数
  注入隐藏消息返工一次，再不过如实交代并追加 verify-failed.jsonl（不含业务数据）；
  FAULT_ARCHIVE 故障钩子确认未设（生产永不生效）。
- 验证：「记账日报」闸静默+正常日报+落档；verify-failed.jsonl 不存在；闸只对 life 生效
  （career 无 verify 字段不挂，行为零变化）。
- 遗留：微信侧（周盘点/称重回归）待用户；jsonl 观察项（出现事件=loop 反复漏步骤）。

## 202612171106 · 事件总线 + 巡检上 mini（发布单 202612170754，批量执行）
- 版本：os-hub `78c9e9f`（PR #25/#26）/ agent-crew `69401f4`（PR #18）
- 干了什么：ask 全量记 task_done/task_failed 到 agent-crew/data/events.db（node:sqlite，
  毫秒级；summary 只含 route/exit/耗时，无任务原文）；「巡检」口令新路由——纯脚本查总线与
  本地库，不进 LLM 秒回；verify jsonl 扫描转事件。
- 验证：巡检脚本+ask() stdio 直调均「巡检无事」秒回；「查账」实跑落 task_done
  route=bills exit=0 且 summary 无原文抽查通过；22 容器全绿；gateway probe ok。
- 遗留：①**patrol 的 anchor/steward 检查项在 mini 静默跳过**（缺省路径 vs deploy/volumes
  真库，按单子未改，报开发者：patrol 宜加 env 覆盖）；②巡检 cron 待用户配置（建议每天
  ask("巡检") 一次）；③微信侧全量验证待用户。



## 202612170033 · 记录处（生活助理 M1）上 mini + Langfuse 项目更名 personal-os（发布单 202612170016）
-


## 202612161917 · langfuse-otel v2 接线升级（发布单 202612161910-langfuse-otel）
- 版本：agent-crew `80231e0`（PR #13）/ os-hub `2c1a0f1`（发布单 + PR #18 INIT ID）
- 干了什么：pi tracing extension 迁移 v4 OTLP（`POST /api/public/otel/v1/traces`，v4
  events_only 模式拒收旧版 ingestion 载荷）；账房（life agent）按需挂载 trace
  （LANGFUSE_HOST 存在才挂，CAREER_LOOP=bills）。
- 验证：langfuse 6/6 healthy + v4.99.0；冒烟两问全绿且观测零污染（intel 军情报告 +
  bills 查账均正常出文）；gateway bootout→probe ok→bootstrap，中断 <1 分钟。
  （本条 2026-12-17 开发侧补记，据发布单执行结果——执行者当时只更了快照未记账。）


## 202612161501 · 账房（生活助理记账）上 mini（发布单 202612161252-bills）
-


## 202612161348 · 202612160038-langfuse 观测栈上线（pi + 龙虾双埋点）
-


## 202612160040 · 配置窗口：CLAUDE-mini 上机 + 龙虾硬规矩注入 + 台账补账
-


## 202612160035 · 注入层落地：CLAUDE-mini 上机 + 龙虾 SOUL 硬规矩
-


## 202612152332 · 202612152053-dojo 讲武堂上线
-


## 202612141814 · agent 层上 mini 完成（军情处+作战处+ask()）+ 服务层发布
-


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
