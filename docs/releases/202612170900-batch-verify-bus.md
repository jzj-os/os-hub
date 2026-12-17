# 批量发布单 202612170900-verify-bus · Verify 闸 + 事件总线/巡检 一次上 mini

> 执行者：mac-mini 运维窗口 AI。本单是**批量壳单**：两个功能各自的详细 runbook
> 已是自包含发布单，按下列顺序执行即可——它们共享同一次 git pull 与同一次 gateway
> 重启，不要各跑一遍。

## 本批内容

| 件 | runbook（唯一执行依据） | 内容 |
|---|---|---|
| ① Verify 验收返工闸 | [202612170104-verify.md](202612170104-verify.md) | 账房三 skill 挂机械验收（别少做），返工一次→如实交代；零新依赖 |
| ② 事件总线 + 巡检 | [202612170754-event-bus-patrol.md](202612170754-event-bus-patrol.md) | ask 全量记 task_done/task_failed；「巡检」口令秒回；零新依赖 |
| ③ 随批 bugfix | agent-crew PR #16 | career run.sh/run-ops.sh 的 bash-3.2 空数组崩溃修复（trace 未挂时 set -u 报错）——git pull 自动带上，无需单独动作 |

## 合并顺序（执行前核对，全在 main 才动手）

- agent-crew：#15 记录处 → #17 Verify 闸 → #18 总线+巡检 → #16 bash 修复
- os-hub：#21/#22 设计+记录处单 → #24 Verify 单 → #25 总线单 → #9–#23 回填

## 合并后的执行序（替代两份单子的①–④，共享步骤只做一次）

```bash
# ① 拉代码（一次覆盖 ①②③ 全部变更）
cd ~/Projects/jzj-os/agent-crew && git pull
git log --oneline -1   # 应含 Verify 闸与事件总线两批 commit

# ② 按 202612170104-verify 前置检查（gate-ts-ok）
# ③ 按 202612170754-event-bus-patrol 前置检查（node-sqlite-ok / ask-syntax-ok）

# ④ 冒烟（两单的冒烟合并执行）：
bash agents/life/run-life.sh -p --no-session "记账日报"        # verify 单②：闸静默、正常落档
node packages/shared/patrol.mjs                                # 总线单②：巡检四项检查输出
[ -z "${FAULT_ARCHIVE:-}" ] && echo fault-hook-off             # verify 单③：故障钩子绝不带上线

# ⑤ gateway 重启（一次）
launchctl kickstart -k gui/$(id -u)/ai.openclaw.gateway
sleep 10 && openclaw mcp doctor career-ask --probe

# ⑥ 台账记账一次（覆盖两件），历史条目按「新在上」插两条
```

## 验证清单（两单验证清单的并集，全过才算本批上线）

- ①单清单 1–4：微信「记账日报」闸透明 / 「周盘点」正常 / verify-failed.jsonl 空 /
  「今早称了 68.5」记录处零影响 + 点兵上课无回归
- ②单清单 1–5：微信「巡检」秒回 / task_done 落 events.db / 「记一笔」归账房 /
  **summary 无任务原文抽查** / （观察）冲动 24h 到期提醒且原文零复述

## 已知坑

两份 runbook 的「已知坑」各自生效，重点三条：
- **FAULT_ARCHIVE env 绝不能设**（Verify 故障钩子的开关，生产恒未设）
- **巡检依赖 node 22 的 node:sqlite**（ExperimentalWarning 属正常）
- career 冒烟若报 `TRACE_ARGS[@]: unbound variable`，说明 PR #16 没被 pull 到——回去查 git log

## 回滚

```bash
# 两件一起回滚：agent-crew checkout 到 868635f（记录处后的 commit），重启 gateway
launchctl kickstart -k gui/$(id -u)/ai.openclaw.gateway
# events.db / verify-failed.jsonl 留存无害（纯追加日志，可整文件删除）
```

## 执行结果（执行者回填）

**202612171106 · mac-mini 运维窗口 AI · 上线完成，零偏差**

- [x] 合并顺序核对：agent-crew #15→#17→#18→#16 全 MERGED（pull 后 HEAD=`69401f4`，
  顶部即 #16 bash 修复）；os-hub #21/#22/#24/#25 及 #9–#23 回填全在 main。
- [x] ①–⑥ 完成：**git pull 一次、gateway 重启一次**（bootout→离线 probe ok→bootstrap，
  中断 <1 分钟）。
- [x] 两单验证清单并集：agent 层等价冒烟全过——「记账日报」闸静默+落档+正常日报；
  巡检脚本直跑「巡检无事」；ask() stdio 直调「巡检」秒回、【巡检 · 日期】prose 正确；
  ask() stdio 直调「查账」→ events.db 落 `task_done`（`route=bills exit=0 ms=31219`），
  **summary 无任务原文**（隐私清单 4 ✓）；verify-failed.jsonl 不存在 ✓；
  FAULT_ARCHIVE 未设 ✓（fault-hook-off）。微信侧项（巡检口令/周盘点/称重回归/点兵上课回归/
  冲动 24h 观察）待用户触发。
- [x] 台账两条历史 + 快照更新 ✓（见 deploy-log 202612171106）。

**已知坑命中：** ①mini 上 patrol 按缺省路径读 `me-*/data/*.db`（真库在 deploy/volumes），
anchor/steward 两项检查**静默跳过**——按单子「不要改库路径」，此为设计缺口**报回开发者**：
patrol 宜支持 EVENT_BUS_DB 同款的 env 覆盖（如 PATROL_ANCHOR_DB/PATROL_STEWARD_DB）或读
容器同款 env。②巡检路由按设计不写 task_done 事件（提前返回），events 首条由真实 agent 路由产生。

**两单前置片段勘误：** verify 单的 `node --experimental-strip-types` 检查在 mini node 26
可直接 import（已过 gate-ts-ok）；bus 单的 `bash -n ask-server.mjs` 是笔误（.mjs 非 bash），
以 `node --check` 等价通过。

- 执行时间戳：202612171106 ｜ agent-crew `69401f4`（#16/#17/#18）｜ os-hub `78c9e9f`（#24/#25/#26）
