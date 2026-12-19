---
name: acceptance
description: mac-mini 验收轮执行器。当用户说「跑验收」「跑一轮验收」「验收核心集」时使用：读 agent-crew e2e/acceptance-baseline.md 基准表，逐条经 career-ask MCP ask() 打真实链路，每条完整输出存产物文件，按断言要点核 ✅/❌，写路径按 E2E 标记清理对账，产出验收报告（含产物）分支 + PR 交用户。
---

# 跑验收轮（acceptance）

把基准指令集在线上真实链路跑一轮，产出可追溯的验收报告与逐条产物。
**基准表是唯一指令源**：跑什么、断什么、清什么，全以
`~/Projects/jzj-os/agent-crew/e2e/acceptance-baseline.md` 为准，不自由发挥。

## 0. 前置核对（不过就停手）

1. `git -C ~/Projects/jzj-os/agent-crew fetch origin && git pull`：基准表取 main 最新
2. `git -C ~/Projects/jzj-os/os-hub status`：干净（有游离改动先按规矩处理）
3. 用户只说「跑验收」→ 跑核心集全部；指定条目号（如「跑验收 1,9,12」）→ 只跑指定条

## 1. 逐条执行

基准表每条一行地跑。执行器（ask-server MCP stdio probe，与发布单冒烟同款）：

```bash
cd ~/Projects/jzj-os/agent-crew && node /tmp/acceptance-probe.mjs "<口令>"
```

probe 脚本（跑前写好，stdio 起 ask-server → initialize → tools/call ask → 收 text）：
- 超时按基准表「超时」列；超时记 ⏸ 该条，继续下一条，不中断整轮
- **每条完整输出存产物文件**：
  `~/Projects/jzj-os/os-hub/docs/acceptance/reports/<YYYYMMDDHHMM>/NN-<slug>.txt`
  （`<YYYYMMDDHHMM>` = 本轮时间戳，一轮一个目录；slug 用口令前 4 字）
- stderr 里的 ExperimentalWarning 属正常，忽略

## 2. 断言

按基准表「断言要点」逐条核，产物文件里 grep 关键词：
- 全中 → ✅；任一不中 → ❌（**引用产物原文行**作证据，不许凭印象判）
- 设计允许的降级（如晨报速览占位、荐文无可荐）按表内说明判过，标 ✅（降级口径）
- 断言拿不准（措辞类）→ 标 ⚠️ 并把产物路径给用户，不硬判

## 3. 写路径清理与对账（基准表类型=写-E2E 的条）

1. 跑后清理：steward 真库（deploy/volumes）`DELETE FROM events WHERE raw_text LIKE '%E2E验收测试%'`
2. 清理前后各查一次 `COUNT(*)`，两个数都写进报告；清后 count = 跑前 count（一轮只新增标记行）
3. 对不上 → ❌ 单独立一条，如实写差异，**不许再跑一遍掩盖**

## 4. 报告

`docs/acceptance/reports/<YYYYMMDDHHMM>/report.md`：

```
# 验收报告 <YYYYMMDDHHMM>
- 范围：核心集 12 条（通过 X / 降级口径过 Y / ❌ Z / ⏸ 超时 W）
| # | 口令 | 结果 | 断言摘要（❌ 附产物证据行） | 耗时 |
（逐条填；❌ 必须贴产物原文）
- 清理对账：写路径条目前/后 count：N → N
- 环境备注：本轮遇到的降级/重启/异常（如有）
```

- 报告与产物**留存**（与一次性人工验收单不同，不删）
- 隐私红线：报告与产物**不得含 me-mind 原文**（巡检/速览输出本身就只有计数，照存即可；人工摘录时别多抄）

## 5. 交付

1. `git -C ~/Projects/jzj-os/os-hub checkout -b docs/acceptance-report-<YYYYMMDDHHMM>`
2. add 报告目录 → commit → push → **`gh pr create`，然后停手**（合并由用户点击）
3. 向用户简报：X 过 / Z 败 / W 超时 + PR 链接；❌ 条目逐条点名
