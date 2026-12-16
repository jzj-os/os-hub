# Loop 架构 · 功能视角

> 2026-12-16 定稿。本文按「每个 loop 干什么」描述 Personal OS 的循环架构，
> 并把它映射到龙虾、事业助理（career）、生活助理（life）上。
> 「谁负责」的三层视角（系统级 / Agent 级 / 模块级）和全部 loop 的状态大表在
> [loops.md](loops.md)。两份文档互补：本文讲功能，loops.md 讲归属与清单。

## 1. 架构图

```
外部事件 ─┐
用户指令 ─┼─▶ 龙虾 OpenClaw（唯一入口）
定时任务 ─┘         │
                   ▼
        ┌──────── Goal Loop ────────┐
        │ 目标 → 拆解 → 任务生成      │
        └──────────┬─────────────────┘
                   ▼
        ┌──────── Task Loop ────────┐
        │ Planning → Execution → Verify ─┐
        │      ▲                         │ 不过：返工
        │      └─────────────────────────┘
        └──────────┬─────────────────┘
                   ▼
              Event Bus（事件表）
                   │
          ┌────────┴────────┐
          ▼                 ▼
     Patrol Loop       Learning Loop
     （巡检）            （改进）

Shared State：SQLite（me-* 四库、档案库）· Memory · Skill · Artifact
Langfuse：全部 loop 的 trace 与评测
```

## 2. 映射总表

| 功能 | 落在哪 | 已有 | 缺口 |
|---|---|---|---|
| 入口 | 龙虾 | 微信指令、cron | 外部事件触发（如账单一上传就触发月账单，现在靠 16–20 号每天轮询） |
| Goal Loop | 龙虾 + me-goals | me-goals 审批队列（propose → 我批准） | 定目标规程、周复盘目标对账、季度 OKR；「任务生成」= KR 缺口 → 向 me-todo 提议待办 |
| Task Loop | career、life 各一个（= loops.md 的 Agent 级） | Planning：口令路由到处 + 选 skill；Execution：pi 调 MCP 工具 | **Verify 与返工完全没有** |
| Event Bus | agent 层（新增） | 无；现在全是同步 ask() + cron | 全部 |
| Patrol Loop | 三方各一份 | 研报心跳、月账单轮询（零散） | 统一巡检：KR 落后、预算超支、冲动 24h 到期、数据管道健康 |
| Learning Loop | 开发侧为主 | e2e 失败 → 改人设 / skill | 运行时反馈（改分类、说「不对」、「没懂」）不回流 |
| Shared State | me-* 库 + 档案 + skill | SQLite、Skill（SKILL.md）、Artifact（奏折、月报 PDF） | Memory 为空（OpenViking 未接，life 本地记忆未选型） |
| Langfuse | 全部 | career、账房 trace 已通；龙虾走 OTLP 插件 | 评测：没有打分。v4 摄取端点只收 score 事件，接入成本低 |

## 3. Goal Loop

细节见 loops.md §3（定目标、季度 OKR）与 §4.3 第 6 步（目标对账）。要点：

- **目标**：me-goals 存 OKR 快照，写真源只走 propose，批准只有我
- **拆解**：每条 KR 绑定数据来源（`source`），周复盘按来源取数写 check-in
- **任务生成**：KR 落后时，龙虾向 me-todo 提议待办（me-todo 的 propose 门禁）；
  点兵只在清单顶部提示缺口，不直接造任务

## 4. Task Loop

两个助理各有一个，结构相同：

| 阶段 | 做什么 | 实现 |
|---|---|---|
| Planning | 判断交给哪个处、加载哪个 skill | ask-server 口令路由（`*_RE` 正则）+ skill 描述匹配 |
| Execution | 按 skill 规程调 MCP 工具 | pi agent loop |
| Verify | 回复前按 skill 的验收项检查；不过就返工一次 | pi extension，`agent_before_settle` 钩子（见 §4.1） |

### 4.1 Verify 机制

- 每个 skill 末尾写一节「验收」，只写**可机械判定**的条目（调了哪个工具、落档了没有、
  回复里有没有某个字段）。语义质量不在这里判，归 Learning Loop 的评分
- extension 读取本轮的工具调用记录，对照验收项。不满足时，在 `agent_before_settle`
  注入一条隐藏消息说明缺了什么，并请求继续一轮（`continue: true`）
- **只返工一次**。第二次仍不满足，回复里必须如实说明哪一步没完成，不能假装完成
- 预算闸（budget-gate）管「别多做」，Verify 管「别少做」，两者是同一机制的两面

### 4.2 Planning 的边界

口令路由是现阶段的 Planning 主体。「一个任务要拆成多个阶段」的真拆解循环不预造，
等出现真实需求再做（loops.md §6.3）。

## 5. Event Bus

最小版：agent 层一张追加写的 SQLite 事件表，不引入消息队列。

| 字段 | 说明 |
|---|---|
| id / created_at | |
| source | career / life / lobster / patrol |
| kind | task_done / task_failed / verify_failed / patrol_alert / goal_changed |
| severity | info / warn / alert |
| summary | 一句抽象描述，**不含 me-mind 原文与交易明细** |
| ref | 指向原始档案的 id（档案在各自库里） |
| handled_at | 龙虾处理后回填 |

- 谁写：ask-server 每次任务结束写一条；Verify 失败写一条；巡检发现问题写一条
- 谁读：龙虾心跳调 `ask("巡检")`，助理读未处理事件，返回值得打扰我的几条。
  不违反「助理只暴露 ask()」，龙虾也不用加新工具

## 6. Patrol Loop

产出全部写进 Event Bus，由龙虾决定要不要找我。

| 谁 | 巡检什么 | 数据来源 |
|---|---|---|
| career | 研报心跳（已有）、战机哨（M4）、主攻项目 N 天未动 | deputy、src-feeds、src-gigs |
| life | 预算超支、冲动决策 24h 到期、连续几天没记录 | me-life events、me-mind impulses.decision_due |
| 龙虾 | KR 落后、跨域冲突（压力 high 但下周排满）、数据管道健康 | me-goals check-ins、shared_status、各服务健康 |

数据管道健康有现成案例：mini 上 src-feeds 采集管道曾指向空库，只能靠人碰巧发现。

## 7. Learning Loop

拆成两半，不让 agent 在运行时改自己：

- **运行时只收集**：我的纠正（改分类、说「不对」、「没懂」重讲）记成 Langfuse score，
  对应 trace 打标。人设里「基建只读」铁律不变，agent 不改自己的 skill
- **改进在开发侧**：定期把打标的 trace 拉出来，转成新的 e2e 剧本，再改 skill，
  仍走「Claude Code 改 + 我审 + PR」

## 8. Shared State

| 类别 | 现状 |
|---|---|
| SQLite | me-goals / me-todo / me-life / me-mind 四库 + life-archive.db + career 档案 |
| Skill | 各助理 `skills/*/SKILL.md`，是 Task Loop 的规程真源 |
| Artifact | 奏折（deputy answers）、课程小结、日报 / 月报档案、月报 PDF |
| Memory | 空。OpenViking 托管只放可上云内容；me-mind 原文与账单明细只留本地 |

## 9. 落地顺序

| 件 | 并入里程碑 | 理由 |
|---|---|---|
| Task Loop Verify | M1 | 价值最高；记录类与账房最先受益 |
| 最小 Event Bus + Patrol | M2 | 周复盘要读「这周出了什么事」，正好用 bus |
| Learning 运行时收集（score） | M2 | 成本低，顺手接 |
| Memory | 未排期 | 生活循环稳定后做 OpenViking 对比实验 |
