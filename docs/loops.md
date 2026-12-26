# 两圈循环总设计 · 目标 / 事业 / 生活

> 2026-12-16 定稿。本文是龙虾（OpenClaw 定目标 + 生活循环）、事业助理、生活助理三个
> 循环体系的**缝合真源**：单模块细节仍以各自 loop 文档为准（career 三处在
> agent-crew `agents/career/docs/`，账房在 `agents/life/docs/bills-loop.md`）；
> 本文管的是它们之间怎么拼、谁触发、数据怎么流、权限怎么分。
> 架构愿景在 architecture.md §5；本文是它的可执行版，冲突处以本文 + 各 loop 文档为准。
> 按功能（Goal / Task / Event Bus / Patrol / Learning）看同一套循环，见 [loop-architecture.md](loop-architecture.md)。
>
> 方法论同前：每个 loop 一轮「需求 → 设计 → 能力 → 实现 → Eval → 迭代」，
> 设计过审后才写代码。

## 1. Loop 架构模型

loop 分三层，按「谁负责」划分：

| 层 | 定义 | 负责者 | 例 |
|---|---|---|---|
| **系统级** | 一次运行要问两个以上助理，或要写 me-goals | 龙虾 | 晨报、周复盘、月度 OKR |
| **Agent 级** | 一个助理的任务循环：接任务 → 分到对应的处 → 执行 → 自检 → 回报 | 助理 | career 任务循环、life 任务循环 |
| **模块级** | 一个处的循环；处下面有几个口令，口令是入口 | 处（skill） | 军情、作战、讲武堂、账房、记录 |

模块级 loop 内部的步骤（如日报先出草稿、确认后才落分类）写在它的 skill 和 loop
文档里，不再往下分层。秒级/分钟级/日周月的运行机制划分见 architecture.md §5.1，
与本文的三层是两回事。

三条结构规则：

1. **上层只调下层入口**：系统级 loop 只通过 `ask(口令)` 调助理，不直接调领域 MCP
   工具。唯一例外是龙虾写 me-goals，因为它是目标账本的执笔人。
2. **供数入口不成文**：被系统级调用的模块级入口只回结构化要点，成文归龙虾。
3. **一份档只有一个编排者**：同一份数据不由两个 loop 各算一遍。例如周复盘不重算钱，
   只引用周盘点的结论。

### 1.1 拓扑

```
        我（微信唯一入口；8902/8901/8903/8899 看板 = 审批与查看）
        │
        ▼
      龙虾 ──────────────────────────────────────────┐
      ① 唯一入口 ② 生活循环（本文 §3/§4）           │ ask("晨报") 等
      ③ me-goals 唯一写者（过门禁）④ 派发与汇总      │
        │              │                             │
        ▼ ask(MCP)     ▼ ask(MCP)                    │
   事业助理 career            生活助理 life           │
   军情/作战/讲武堂/（战机哨）  账房 /（记录类/周复盘）  │
        │ 只读事业 KR         │ 只读生活 KR          │
        └──────────┐  ┌───────┘ ┌── 只读 me-mind 抽象出口
                   ▼  ▼         ▼
              me-goals（目标账本，8902）me-mind（心理，8903）
              me-todo（deputy，8899）   me-life（steward，8901）
                   src-feeds / src-gigs / src-bills / src-we-mp-rss
```

## 2. Loop 总表

8 个 loop：龙虾 3 个，事业助理 3 个，生活助理 2 个。一个 loop 下面可以有几个口令，
口令是入口，不单独算 loop。两个助理各有一个任务循环（接任务 → 分到处 → 执行 → 检查 →
回报），它是机制，不计入，见 [loop-architecture.md](loop-architecture.md) §4。

状态：✅ 运行中（已上 mini）· ◐ 运行中，差 cron 或增强 · 🔨 规划（括号是里程碑，见 §8）
平台件（不计 loop）：Task Loop Verify 闸、事件总线 + 巡检（Patrol）——2026-12-17/18 已上 mini。

| 归属 | loop | 管什么 | 口令 | 节律 | 状态 | 还差什么 |
|---|---|---|---|---|---|---|
| 龙虾 | 晨报 | 每天一份：外面的变化 + 今天干什么 + 生活速览 | 晨报 | 每日 08:00 | ◐ | 配 cron；生活速览段（M2） |
| 龙虾 | 周复盘 | 一周对账：两个助理交数，KR 落后时提议加待办或调目标，按压力定下周负荷 | 周复盘 | 周日 21:00 | ◐ M2.1/M2.3 已实现（2026-12-19） | M2.2：me-goals OpenSpec `add-checkins-and-kr-source` 待批落地；mini 配 cron；lobster-rules.md 追加段同步 mini SOUL |
| 龙虾 | 目标 | 定目标、每月出下月 OKR，你在看板批准 | 定目标 | 随时 + 月末 | 🔨 M3（提案已出） | M3.1 同一份 OpenSpec 批准落地；M3.2 SOUL 定目标规程已成文（lobster-rules.md）待同步 mini；M3.3 月末升级挂周复盘编排 |
| 事业 | 军情 | 外面变了什么：研报、荐文、即答 | 直接问 | 研报每 30 分钟，荐文 12:30 | ✅ | 战机哨（M4）：加接单与市场机会 |
| 事业 | 作战 | 现在怎么赚钱：今日清单、晚间对账 | 点兵、复盘 | 08:30、21:45 | ✅ | ~~KR 缺口提示、给周复盘交数~~ 均已实现（2026-12-19：点兵 ①′ 缺口提示；复盘 §6 周窗口） |
| 事业 | 讲武堂 | 我自己变强：备课、上课 | 备课、上课、没懂 | 按需 | ✅ | —（mini 冒烟已过 202612152332） |
| 生活 | 账房 | 钱花在哪：日报、周盘点、月账单、随手账、查账 | 记账日报、周盘点、月账单、记一笔、查账 | 日报每日早，周盘点周一，月账单 16–20 号 | ✅ | 配 3 条 cron（用户手工） |
| 生活 | 记录 | 身体与状态：运动、饮食、体重、打卡、压力、冲动 | 记运动、称重、打卡、有点压力 | 随口说 | ✅ | 微信侧人工验收（见 docs/acceptance/） |

合计 8 个：✅ 5 · ◐ 1 · 🔨 2。记录处验收单：docs/acceptance/20261218-loops.md；
Task Loop Verify 与事件总线已作为平台件上线（loop-architecture.md §4/§5/§6）。

## 3. 目标循环（me-goals 是账本，龙虾执笔）

### 3.1 现状对账（2026-12-16 探查）

me-goals 已有且**不改造**的：
- OKR 以**整份快照**存 `versions.doc`（objectives[].key_results[].progress 0-100），
  至多一份 active（`app/store/db.py:68-77`）
- **完备的门禁队列**：`propose → 看板 approve → 派发`，8 个写 action 白名单，
  approve/reject 是用户专属、分身仅代调（`app/store/proposals.py`、`app/mcp_server.py`）
- HTTP 写端点仅 approve/reject/activate（人类直批），看板 8902

me-goals 缺的（走它自己的 OpenSpec 补，见 §7 M2）：
- **check-in 记录**：新表 `checkins(id, kr_id, value, confidence, source, note, created_at)`
  ——周复盘时龙虾落笔的「本周 KR 走到哪了」流水，progress 只留最新值
- **KR 来源绑定**：`update_key_result` args 加可选 `source` 键（如
  `"steward:fitness"` / `"gigs:orders"` / `"bills:monthly"` / `"manual"`），
  存进 doc JSON，不改门禁与版本机制

### 3.2 定目标 loop（对话，随时）

1. 我对龙虾说想立/调目标（自然语言）
2. 龙虾读 active OKR → 起草目标/KR 变更 → `propose`（reason 必填，写清楚动机）
3. 我在看板（8902）点批准——**批准动作只有我**，龙虾绝不自批
4. 批准后龙虾 `switch_active` 打快照留版本；KR 补 `source` 绑定（同一 propose 或追加）

> 口径：定目标不需要专门口令也能走（微信闲聊里说清即可）；「定目标」口令只是
> 显式入口，龙虾识别后进入同一 propose 流程。
> **主动性（2026-12-16 用户补充）**：龙虾不只被动接指令——周复盘目标对账（§4.3 第 6 步）
> 与月度复盘（§3.3）发现缺口/超额时，**主动来问我**要不要调目标、要不要加新待办
> （待办提议走 deputy propose），我批准才落。

> 口径：定目标不需要专门口令也能走（微信闲聊里说清即可）；「定目标」口令只是
> 显式入口，龙虾识别后进入同一 propose 流程。

### 3.3 月度 OKR 循环（月末，周复盘的升级版）

OKR 按月出（2026-12-16 用户定稿）。每月最后一个周日的周复盘（§4.3）自动升级为
月度复盘，追加三步：

1. 龙虾读 me-goals `review()`（进度汇总）+ 本月 check-ins 流水 → 出**趋势小结**
2. 龙虾起草下月 OKR（保留/调低/放弃/新增，每条写依据：check-in 趋势 + 本月负荷）→
   `propose(create_version)`，`parent_id` 挂当前 active 版本
3. 我批准 → 新版本 activate；旧版本自动 archived

## 4. 生活循环（本文设计重点）

### 4.1 记录类 loop（对话直落写）

生活助理目前只有账房。补**记录类**：复用 me-life / me-mind 现成的写工具
（me-life：log_workout / log_meal / log_body / check_in / log_commute；
me-mind：log_checkin / log_pressure / impulse_checkpoint）。

- **人设**：`agents/life/prompts/life.md`（与 bills.md 并存）——铁律复用账房八条 +
  新增两条：**me-mind 原文不出门**（对龙虾/晨报只给 shared_status 级抽象）；
  记录型直落写，不重复确认（但金额/数值要复述一遍再落）
- **skill**：`agents/life/skills/records/`——一个 skill 管全部记录类：识别领域
  （运动/饮食/身体/通勤/打卡/压力/冲动）→ 调对应工具 → 回复确认含关键字段
  （如「已记：跑步 5km @ 今早」）
- **口令**：`记运动 / 记饮食 / 称重 / 通勤 / 打卡 / 有点压力 / 冲动上头`
  （ask-server `LIFE_RE` 扩词；冲动类触发 me-mind 24h 决策检查单，助理只代记不代决）
- **隐私**：me-mind 直写保留在生活助理内；对外的只有 shared_status（架构 §6 红线）

### 4.2 晨报生活段

现有晨报 = 军情 report + 作战 standup 拼接。**追加第三段**（life 取数，龙虾拼接）：

- me-life 昨日/本周摘要（结构化数字：运动/饮食/体重趋势，me-life 已有 summarize 编排）
- me-mind `shared_status`（压力等级/打卡连续天数——**抽象级，原文不出门**）
- 账房昨日要点（日报一句话版；详细版仍走「记账日报」）

实现：ask-server 晨报链追加 `ask_lify→ask("生活速览")`？——不新增口令，
life 侧加 query 类 skill「生活速览」（纯只读汇总），晨报链调用之。

### 4.3 周复盘 loop（两圈的十字路口）

**触发**：每周日 21:30 龙虾 cron「周复盘」（也可口令手动）。

SOP（龙虾编排，两助理各答各的）：

1. **取数**：龙虾分别 ask——
   - career `ask("复盘")`（作战处周度大复盘，现有 loop 扩展周窗口口径）
   - life `ask("周复盘")`（新 skill：调 me-life `review.assemble` 周窗口 sections +
     `insights.assemble` 信号条目 + 账房周盘点要点 + me-mind `get_week_data`；
     **只回结构化 sections，不成文**——成文是龙虾的活，me-life review.py 设计如此）
2. **成文**：龙虾把两段 sections 缝成周复盘正文（微信可读），推给我
3. **五问落库**：我对正文里的五问（主因/反复/缓解或加重/进步/下周焦点）表态或补正 →
   龙虾转给 life 调 me-mind `save_weekly_review`（记录型直落）
4. **check-in 落笔**：龙虾按每条 KR 的 `source` 绑定向对应助理要数
   （「接单数问 career、运动次数问 life、月支出问账房」）→ 龙虾**自己**写
   me-goals check-ins（一行一 KR：value/confidence/source/note）
5. **定负荷**：龙虾读 me-mind `shared_status`（low/mid/high + 打卡连击）→
   在周复盘结尾写「下周排期倾向」（high → 减量；low → 可加码），点兵 SOP 读取此倾向
6. **目标对账（OKR 缺口反推行动）**：龙虾把每条 KR 的「本周应到 vs 实到」摆出来
   （应到 = 目标总量按周数线性折算），缺口驱动两类**主动提议**——
   - **进度缺口**（KR 落后）：提议加新待办/项目补缺口 → `propose` 进 deputy
     （真源写走门禁，我批准才落）；或提议调低/改写该 KR → `propose` 进 me-goals
   - **超额完成**（KR 提前达成）：提议上调目标或立新 KR，同样走 propose
   - 提议在周复盘正文里单列一节「目标对账」，每条带依据（数据 + 缺口算式）；
     **只提议不擅动**，批准动作永远在我
7. **日常外溢**：点兵 SOP 增加「KR 缺口提示」——本周应到 vs 实到差得远的 KR，
   点兵时在清单顶部提示一句（如「OKR 对账：接单进度落后，今天优先推 XX」），
   不新增待办、只在清单里提示（加待办仍走周复盘的提议流程，避免点兵每天造任务）

### 4.4 与账房的关系

账房三循环不变；周盘点仍是账房自己的 loop。周复盘里的「支出」只取
周盘点的一句话结论 + `category_jumps` 信号（me-life insights 已实现），不重复算钱。

## 5. 门禁分级（REQ-001 落地口径）

| 数据 | 层级 | 策略 | 机制在哪 |
|---|---|---|---|
| me-goals 快照 / O / KR | 真源·决策级 | propose → 我批准 | me-goals proposals 队列（已有）|
| me-goals check-ins | 记录型（周度、带 source 可重建） | 直落，写权仅龙虾 | 新表（M2）|
| me-life 记录（运动/饮食/身体/通勤） | 记录型 | 直落 | me-life 写工具（已有）|
| me-mind 全部（打卡/压力/冲动/周复盘五问） | 记录型·隐私 | 直落、只增不改、原文不出门 | me-mind MCP（已有）|
| 账房分类 / 预算 | 记录型（预算=消费控制记录） | 两阶段确认 / 直落 | 已有（bills-loop）|
| me-todo 真源（项目/答案/课程） | 真源·决策级 | propose | deputy（已有）|
| 派生物（奏折回答/课程小结/日报档案） | 派生物 | 直落可删 | 各 loop 文档已定 |

判断三问不变：**可逆吗？驱动决策吗？高频吗？**框架抽公共代码仍等第三个场景
（check-ins 即第三个，M2 落地后回头评估 REQ-001 是否立项）。

## 6. 事业循环收尾（不动已有设计，只圈边界）

### 6.1 已上线部分
军情处、作战处、讲武堂的细节见各自 loop 文档；
本文唯一的改动是 **复盘加周窗口口径**（§4.3 第 1 步）与 **晨报加生活段**（§4.2）。

### 6.2 战机哨（P3，排最后一个里程碑）
边界维持 DESIGN.md：给 src-gigs 建只读 MCP → 军情处取料从「只吃 feed-curator」
扩成「+ src-gigs」，复用心跳循环与简报格式，不新设模块。
**前置勘测**：src-gigs 数据质量与采集稳定性（CDP 9222 搭车模式）——M4 开工前先勘测。

[RL 数据源部署提案](rl-monitor.md) 已拆分首批联调步骤，真实采集稳定性待验证。

### 6.3 L0 任务循环（pi extension 拆解执行）
横向壳，两圈共用。当前 ask-server 关键词路由已覆盖真实场景；真拆解循环等出现
「一个 ask 需要多个阶段才能答」的真实案例再做，不预造抽象。

## 7. cron 总表

时刻取自 mini 部署台账；「已配」= 龙虾 cron 已建并核对过推送渠道。

| 任务 | 时刻 | prompt | cron |
|---|---|---|---|
| 研报心跳 | 每 30 分钟 | launchd com.jzj.intel-heartbeat | 已配 |
| 晨报（军情 + 作战 + 生活速览） | 每天 08:00 | ask("晨报") | 未配 |
| 点兵 | 每天 08:30 | ask("点兵") | 已配 |
| 记账日报 | 每天早上，排在点兵后（如 08:45） | ask("记账日报") | 未配 |
| 荐文 | 每天 12:30 | 荐文 cron | 已配 |
| 复盘 | 每天 21:45 | ask("复盘") | 已配 |
| 周复盘（两圈） | 周日 21:00 | 口令「周复盘」，龙虾按 SOUL 规程自己编排 | 口令已就绪，cron 待用户配（M2） |
| 周盘点（账房） | 周一 09:00 | ask("周盘点") | 未配 |
| 月账单 | 每月 16–20 号 09:00 | ask("月账单") | 未配 |
| 月度 OKR | 每月最后一个周日的周复盘自动升级 | 同周复盘，追加 §3.3 | 待建（M3） |

> 「周复盘」是新口令：龙虾**不转单助理**，由它自己编排（取数→成文→check-in→负荷），
> ask-server 路由需要加 `WEEKLY_RE` 在 LIFE_RE 之前拦截（career 的「复盘」口径不变）。

## 8. 实施里程碑

前置 M0 不写代码，其余按依赖排。功能件（Verify、巡检、事件表、打分）的定义见
[loop-architecture.md](loop-architecture.md)，这里只排进度。

| 里程碑 | 业务交付 | 功能件 | 设计稿 | 新增代码 |
|---|---|---|---|---|
| **M0 收口** | 晨报、讲武堂、账房 3 个已部署 loop 转运行中 | — | 无 | 无：换智谱 key、配 4 条龙虾 cron、微信验证、合并回填 PR |
| **M1 记录处** | 「记运动 / 称重 / 打卡 / 有点压力 / 想辞职」能用 | Verify 返工（两助理共用） | agent-crew `agents/shared/docs/verify.md`、`agents/life/docs/records-loop.md`（PR #14） | agent-crew |
| **M2 周复盘** | 周日 21:00 全自动周复盘；晨报带生活段；点兵带 KR 缺口提示 | 最小事件表 + 巡检 ✅、纠正记成 Langfuse 打分 | 龙虾侧 `lobster/docs/weekly-review-loop.md` ✅ | agent-crew 侧已实现（2026-12-19：life-weekly skill / career 周窗口 / 点兵缺口提示 / 路由+e2e WK·O8）；me-goals（check-in 表、KR 来源）OpenSpec `add-checkins-and-kr-source` 已立待批 |
| **M3 目标循环** | 随口定目标、每月出下月 OKR 草稿 | — | 龙虾侧 `lobster/docs/goal-loop.md` ✅ | M3.1 同上 OpenSpec；M3.2 SOUL 规程已成文（lobster-rules.md §6/§7）待同步 mini；M3.3 月末升级挂周复盘编排 |
| **M4 战机哨** | 研报带商机信号 | — | 待写（先勘测 src-gigs） | src-gigs 只读 MCP + agent-crew |

依赖关系：M0 不阻塞开发，但不做的话已部署的 loop 一直停在待验收。M1 → M2（周复盘要
记录数据和生活供数）；M2 → M3（月度复盘吃 check-in 趋势）；M4 独立。

## 9. 决策记录（2026-12-16 用户定稿）

8 个 loop 全部过审：晨报、周复盘按本文设计；目标改为**按月出 OKR**（§3.3）；
军情、作战、讲武堂、账房、记录按现有设计。

| # | 决策 | 定稿 |
|---|---|---|
| D1 | 周复盘时点 | 周日 21:00，次日点兵吃负荷 |
| D2 | check-ins 写法 | 直落，写权仅龙虾 |
| D3 | KR 数据来源绑定 | KR 加可选 `source` 键 |
| D4 | 周复盘五问落库 | 我对龙虾成文表态，龙虾转生活助理落库 |
| D5 | 晨报生活段 | 默认开 |
| D6 | 周复盘口令 | 新增「周复盘」，龙虾编排；作战的「复盘」保持日级 |
| D7 | OKR 周期 | 按月；月末那次周复盘升级为月度复盘 |

## 10. 待定问题

- src-gigs 只读 MCP 的工具面（等 M4 勘测）
- OpenViking 记忆接入时机（本文不含；等生活循环稳定后做对比实验）
- 生活助理本地记忆选型（me-mind 原文级检索，architecture §5.2「待选型」）
