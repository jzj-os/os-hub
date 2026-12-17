# 发布单 202612170754-event-bus-patrol · 事件总线 + 巡检上 mini

> 执行者：mac-mini 运维窗口 AI。本单自包含，按序执行；卡住就停手回填「执行结果」，
> 不要自由发挥（基建只读原则：除本单明确列出的文件外不动任何配置）。

## 版本

| 项 | 值 |
|---|---|
| 主题 | 最小事件总线上线：ask 全量记 task_done/task_failed、verify 失败转事件；龙虾心跳新增「巡检」（秒回，无 LLM） |
| agent-crew | feat/event-bus-patrol（**需先合并**；含设计稿 event-bus.md） |
| os-hub | 本文件所在 PR |
| 设计真源 | agent-crew `agents/shared/docs/event-bus.md`（决策记录 D1–D5） |
| 新增依赖 | **无**。node:sqlite（node 22 内置），无新服务、容器、端口、MCP server |

## 变更面（先读再动手）

- **agent-crew**（git pull 后新增/改动）：
  - 新增 `packages/shared/event-bus.mjs`（总线模块 + CLI）、`packages/shared/patrol.mjs`（巡检执行体）
  - `agents/career/ask-server.mjs`：任务结束写事件 + verify jsonl 扫描 + 「巡检」路由
  - 新增 `agents/shared/docs/event-bus.md`、e2e/run-patrol.sh
- **数据落点**：`~/Projects/jzj-os/agent-crew/data/events.db`（首跑自动建目录建表；
  data/ 已 gitignore）。summary 只含路由名 / exit / 耗时 / skill 名 / 巡检结论句，
  **不含任务原文、me-mind 原文、交易明细**（D2 隐私口径）
- **行为变化**：所有 ask 调用结束时多一次本地 SQLite 写（毫秒级）；微信里对龙虾说
  「巡检」走新路由，不进 agent、秒回；其余路由行为零变化
- **不碰**：me-mind / me-life 库只读查询（纯打开不建表），openclaw 配置零改动

## 前置检查（不过就停手）

```bash
cd ~/Projects/jzj-os/agent-crew && git log --oneline -1   # 确认已 pull 到含 event-bus 的 main
node -e "require('node:sqlite')" 2>&1 | grep -q Warning && echo node-sqlite-ok   # 有 Experimental 警告即正常
bash -n agents/career/ask-server.mjs && echo ask-syntax-ok
```

## 部署步骤

```bash
# ① 拉代码（PR 合并后）
cd ~/Projects/jzj-os/agent-crew && git pull

# ② 冒烟：直接跑巡检脚本（不经 ask，看四项检查输出；mini 数据少，「巡检无事」是正常）
node packages/shared/patrol.mjs

# ③ 重启 gateway（ask-server 子进程重新拉起，吃到新路由与事件写入）
launchctl kickstart -k gui/$(id -u)/ai.openclaw.gateway
sleep 10 && openclaw mcp doctor career-ask --probe

# ④ 巡检 cron 建议（用户手工配置项，AI 不代配，提醒用户即可）：
#    每天 ask("巡检") 一次（可与晨报错开，如 12:30）；周复盘前 ask("巡检") 亦可
```

## 验证清单（全过才算上线）

```bash
# 1. 微信对龙虾说「巡检」→ 秒回【巡检 · 日期】prose（数据少就是「巡检无事」，不是超时）
# 2. 微信对龙虾说「记账日报」→ 正常日报；随后 ~/Projects/jzj-os/agent-crew/data/events.db
#    里应多一条 task_done（source=life，route=bills）
# 3. 微信说「点兵」「上课」正常（career 路由无回归）；ask("巡检") 之外的行为零变化
# 4. events.db 无任务原文（sqlite3 查 summary 列，应只有 route=xxx exit=… 一类）
# 5. （观察项）若 anchor 库有 open 状态 impulse 且 24h 内到期，巡检应提醒「冲动决策」
#    且 prose 不含冲动原文
```

## 已知坑

- **巡检依赖 node 22 的 node:sqlite（实验特性）**：stderr 会出现 ExperimentalWarning，
  属正常，不是故障
- **patrol 只读 me-* 库不建表**。库路径解析（2026-12-17 修，event-bus.md D6）：
  env `ANCHOR_DB`/`STEWARD_DB` → 兄弟仓库 `data/`（开发机）→ `deploy/volumes/`（mini
  真库自动探测）。**首版只认开发机路径，mini 上三项库检查静默跳过**——若 mini 仍跑
  旧版 patrol（无 D6 探测），「巡检无事」部分失真，重新 git pull 即修
- **事件无限流**：每次 ask 一条 task_done + 可能的 verify_failed，量级极小；
  ack 由巡检自动做，不需要人工清理

## 回滚

```bash
launchctl kickstart -k gui/$(id -u)/ai.openclaw.gateway
# 彻底下线：agent-crew checkout 上一 commit，重启 gateway。
# events.db 留存无害（纯追加日志，可整文件删除）。
```

## 部署后记账（必做）

按 `docs/deploy-log.md` 记账规矩更新：无新端口、无新服务（data/events.db 为
agent 层内文件）；历史条目记「事件总线 + 巡检上线，巡检 cron 待用户配置」。

## 执行结果（执行者回填）

**202612171106 · 按 202612170900-batch-verify-bus 批量执行（共享 pull/重启），本单部分全过**

- [x] 前置检查：node-sqlite-ok ✓（node v26.15.0，ExperimentalWarning 属正常）；
  ask-syntax-ok ✓——**单子笔误**：`bash -n` 用在 .mjs 上必失败，以 `node --check` 等价通过。
- [x] ①–③ 完成（合并进批量单执行）；④ 巡检 cron（建议每天 ask("巡检") 一次）已列入用户待办。
- [x] 验证清单（agent 层等价）：巡检脚本直跑「巡检无事」✓；ask() stdio 直调「巡检」
  秒回、prose 正确 ✓；ask() stdio 直调「查账」→ events.db 落 task_done
  （`route=bills exit=0 ms=31219`）✓；**summary 无任务原文**（sqlite3 抽查）✓；
  「点兵/上课」回归归微信侧待用户。巡检路由按设计不写 task_done（提前返回），无异常。
- [x] 遗留与已知坑：**anchor/steward 两项巡检在 mini 静默跳过**——patrol 按缺省路径读
  `me-*/data/*.db`，真库在 deploy/volumes（container env 锚定）。按单子未改库路径，
  **报回开发者**：patrol 建议支持 env 覆盖（同 EVENT_BUS_DB 口径）。事件无限流确认
  （首日 1 条，ack 自动）。

- 执行时间戳：202612171106 ｜ agent-crew `69401f4` ｜ os-hub `78c9e9f`
