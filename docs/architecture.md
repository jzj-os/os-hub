# Personal OS 架构说明

> 状态：v0.4（2026-12-12）。v0.4：架构图体现 me-goals 读写分离；§8 按现状重写（org + bin/os，软链接机制已成历史）；全文档旧名清理。v0.3（2026-12-12）。v0.3：能力层拆成个人数据层（`me-`）和外部数据层（`src-`），仓库统一按「层-职能」改名（见第 3 节，已执行）。v0.2：龙虾定位为长期保留的指挥 agent；两个助理用 pi 装配、能力层不改造；补充 loop 设计、端到端测试、OpenViking（火山云）与目标循环。标注「待定」的地方见 [roadmap.md](roadmap.md#待定问题)。

## 1. 定位与目标

Personal OS 是我一个人用的个人操作系统，覆盖目标、事业&金钱、生活&健康三个领域。

现在有 10 个仓库，在 GitHub 组织 `jzj-os` 下按「层-职能」分层命名。这一轮要解决的两个问题已经落地：

- ~~开发管理乱~~：已由 os-hub（repos.yaml + bin/os）和统一目录 `~/Projects/jzj-os/` 解决。
- **想系统地学 agent**：组里在用 pi 框架做 agent 开发，配套的记忆（OpenViking）、评测（Langfuse）我想真正学会。agent-crew 就是练手场：有真实的工具、真实的记忆需求、真实的对话数据。

另一个产品目标：做一个手机 app，在地铁上、开车时像私人助理一样讲知识、做交互，弥补微信只有文字的单调。

## 2. 整体架构

```
交互      微信 · 手机 app（P5，语音为主）
              │
指挥      龙虾 OpenClaw（mac-mini，长期保留）
          唯一入口 · 生活循环 · 派发汇总 · me-goals 唯一写者（过门禁）
            │ MCP ask                 │ 写 check-in / 快照
    ┌───────┴────────┐                │
    ▼                ▼                ▼
助理  事业助理（pi 装配）      生活助理（pi 装配）
      人设/skill/任务循环/记忆  人设/skill/任务循环/本地记忆
      │   │ 只读本领域 KR       │   │ 只读本领域 KR
      │   └──────────┐  ┌──────┘   │
      │              ▼  ▼          │
      │        ┌──────────────┐    │
      │        │ me-goals 目标 │◄──┘（唯一写者）
      │        └──────────────┘
      ▼ 本领域工具                  ▼ 本领域工具
me-   me-todo 待办                me-life 生活
      me-mind 心理（生活助理）
src-  src-feeds 资讯   src-gigs 商机   src-bills 账单   src-we-mp-rss / RSSHub
```

核心原则：

- **只有一个对话入口。** 我只和龙虾说话，不直接面对两个助理。这样不会出现「微信里说过的事，app 不知道」这种两个大脑的割裂。
- **龙虾是指挥 agent，长期保留。** 它只做五件事：① 唯一对话入口（微信，以后加手机 app）；② 跑生活循环（晨报、晚间复盘、周复盘、月度 OKR）；③ 管方向，独占 me-goals（目标）的**写权**（check-in、快照、调目标，过门禁）；④ 派发与汇总，领域内的事交给对应助理，跨领域的事分别问再自己权衡；⑤ 助理提出的待审批改动由它提醒我。除写 me-goals 外，它不直接调领域工具，这样它的工具少、上下文干净。
- **助理用 pi 装配，me-/src- 层不改造。** pi 的长处是装配（人设、skill、extension、MCP），所以助理是「pi + 本领域 MCP 工具 + skill」，me- / src- 的系统原样当工具用，不把 pi 塞进去改造。它们的 FastAPI 和看板保留，作为我审批和查看数据的地方。以后的新功能先做成 MCP 工具 + skill，UI 只留门禁页和只读看板。（2026-12-12 评估过把 me-goals / me-todo / me-life / me-mind 合并成一个统一的结构化存储，决定不做，保持现状。）
- **助理只对外暴露一个 MCP 工具 `ask(task, context)`。** 龙虾挂两个 MCP 就能调用助理，不依赖 OpenClaw 内部机制，助理也能单独测试。
- **技术栈一致。** 龙虾本身基于 pi（OpenClaw 依赖 `@mariozechner/pi-agent-core` 等包），助理用 pi 1.0（`@earendil-works/*`），龙虾可以当学习对照。
- **me-/src- 层不调 LLM（src- 采集内部除外）。** me- 四个系统是纯逻辑后端，「听懂」都在 agent 侧。src- 系统（src-feeds / src-bills / src-gigs）内部可以有 AI，仅用于采集和解析。

## 3. 系统清单

端口为开发机与仓库文档中的口径，线上 mac-mini 的实际端口以部署为准。

**命名规则：前缀表示层，后缀表示职能。**

| 层 | 前缀 | 存什么 |
|---|---|---|
| 总管 | `os-` | 管理层：清单、脚本、文档、基础设施 |
| agent 层 | `agent-` | 不存数据，负责理解、判断、执行 |
| 个人数据层 | `me-` | 关于我的事实；agent 写入，重要改动要我批准；系统本身不调 LLM |
| 外部数据层 | `src-` | 外面的信息从这里进来；agent 以读为主，也会改配置、做标记（已读、收藏、交付回填），但不在这里记关于我的事实 |

个人数据层的 4 个系统存储方式相同，但语义和规则各不一样（版本快照、状态机、隐私红线），所以**同层不合并**，保持独立仓库，只统一写法和门禁方式。

| 新名 | 原名 | 职能 | 归属 | 栈 | 存储 | 看板端口 | MCP |
|---|---|---|---|---|---|---|---|
| os-hub | harbor | 总管 | — | 脚本 + 文档 | — | — | — |
| agent-crew | （新建） | 两个 pi 助理 + 龙虾配置 + 端到端测试 | — | TS | — | — | 对外 `ask`（事业助理已上线：军情处/作战处/讲武堂 6 loop） |
| me-goals | compass | 目标（OKR） | 龙虾独占写权；两助理只读本领域 | Py + FastAPI + fastmcp | SQLite | 8902 | stdio |
| me-todo | deputy | 待办（项目、主攻、情报问答、讲武堂） | 事业助理 | Py + FastAPI + 官方 mcp SDK | SQLite | 8899 | stdio |
| me-life | steward | 生活（运动、饮食、身体、通勤、消费汇总） | 生活助理 | Py + FastAPI + fastmcp | SQLite | 8901 | stdio |
| me-mind | anchor | 心理（打卡、压力、模式、冲动） | 生活助理 | Py + FastAPI + fastmcp | SQLite | 8903 | stdio |
| src-feeds | feed-curator | 资讯 | 事业助理 | Py 3.14 + 官方 mcp SDK | MySQL | 9003 | HTTP |
| src-gigs | order-scout | 商机与接单 | 事业助理 | TS pnpm monorepo + Prisma | Postgres | 3100 | stdio（gigs，只读 `query_rl`；2026-12-27 代码已实现，待部署验收） |
| src-bills | credi-insights | 信用卡账单 | 生活助理（经 me-life） | Next.js + Prisma | MySQL | 3000 | stdio |
| src-we-mp-rss | we-mp-rss | 公众号 RSS（上游 fork，保留原项目名） | 事业助理（经 src-feeds） | Py | MySQL | 9001 | 无 |

**改名范围**：只改 GitHub 仓库名、本地目录、git 远端和 `repos.yaml`。代码里的包名、MCP 名字、环境变量（如 `STEWARD_DB`）、数据库文件名暂时不动，所以 me-life 里的程序仍叫 steward。**改名已于 2026-12-12 执行完毕**：9 个仓库转入 GitHub 组织 `jzj-os`，本地统一在 `~/Projects/jzj-os/`；mac-mini 同远端步骤也已执行完毕（原 ops.md §6.1，已归档进 git 历史）。

基础设施（不属于任何仓库）：

| 组件 | 用途 | 开发机 | 备注 |
|---|---|---|---|
| RSSHub | src-feeds 的 RSS 桥接 | os-hub `infra/docker-compose.yml`，1200 | src-feeds 部分文档写 9002，两边口径待统一 |
| MySQL | src-feeds / src-we-mp-rss / src-bills | brew，3306 | |
| Postgres | src-gigs | brew，5432 | |
| Chrome 调试浏览器 | src-gigs 采集复用 CDP 会话 | 9222，手动开 | |

## 4. 分层与调用规则

1. **助理之间不直接通信。** 跨领域的问题（例如「这周状态差，这个单要不要接」）由龙虾分别问两个助理，再自己权衡。
2. **`me-` 之间不直连。** me-goals / me-todo / me-life / me-mind 互相不调用。
3. **me-goals 写权归龙虾，读权分领域。** 两个助理各有只读工具，只能看到自己领域的 KR（事业 KR 给 career，生活 KR 给 life）；check-in、版本快照、调目标都只有龙虾能写，过门禁。周复盘时龙虾向助理要数，自己落笔。
4. **`me-` 可以调用本领域的 `src-`，反过来不行。** 现有直连都符合：me-todo → src-feeds（HTTP）、me-life → src-bills（MCP stdio）、src-feeds → src-we-mp-rss（HTTP，同层的数据源链）。
5. **每条跨系统调用只有一个出口模块。** 沿用 me-todo `services/curator.py` 的做法：集中封装、统一错误转译、下游不可用时降级。
6. **门禁规则**：会改动「真源」的写操作（项目状态、OKR）走提议 → 我批准；记录型数据（打卡、饮食、情绪）直接写入。目前 me-todo 与 me-goals 各有一份门禁实现，等第三个系统需要时再抽成公共代码。

## 5. Agent 设计（愿景 vs 已落地）

两个助理是我学习 agent 的主战场。loop、记忆、测试从第一个助理开始就要有。

**先对账（2026-12-16），再读愿景**——下面 5.1–5.4 是设计愿景，落地情况以本表为准：

| 设计项 | 状态 |
|---|---|
| 事业助理 `ask(task)` MCP | ✅ 已上线 mini（军情处/作战处/讲武堂共 6 loop，路由：晨报 > 点兵/复盘 > 上课/备课 > 军情默认，口令表见 [usage.md](usage.md)） |
| 生活助理 | ❌ 未开始（P4） |
| 任务循环（pi extension 拆解执行） | ◐ 部分：回合内 loop 用 pi 自带；extension 目前只做了预算闸（语料 ≤N 次），任务拆解循环未做 |
| 端到端测试 | ✅ 已落地但形态不同：bash harness + 断言剧本（agent-crew `e2e/`，真 MCP + 真库种删数据），不是 SDK 驱动 + LLM 评分 |
| Langfuse trace | ◐ 部署物与埋点已落地（自托管 compose `deploy/langfuse/`；龙虾走原生 OTLP 插件直连，pi 助理走 tracing extension），mini 上线待执行 |
| OpenViking 记忆 | ❌ 未接；当前「记忆」真源 = me-todo（待办/学习/问答）+ 各看板 DB，agent 无会话外记忆 |
| 战机哨（RL 专家平台机会查询，src-gigs 只读 MCP） | ◐ 代码已实现（2026-12-27）：src-gigs 契约 / 持久化 / 采集框架 / 只读 MCP `gigs`，agent-crew 的 Skill、路由、E2E；端到端 R1–R7 真实模型通过。**尚未部署**；两站登录后的页面待负责人现场核对，详见 [rl-monitor.md](rl-monitor.md) |
| me-goals 目标循环 | ❌ 未开始（P3） |
| 生活循环（晨报/周复盘） | ◐ 晨报已可手动触发（军情+作战拼接）；龙虾 cron 与周复盘未配 |

### 5.1 三层 loop

| 层 | 周期 | 谁来跑 | 说明 |
|---|---|---|---|
| 回合内 | 秒级 | pi 自带的 agent loop | 调工具 → 看结果 → 再调 |
| 任务 | 分钟到小时 | 助理内，用 pi extension 实现 | 接任务 → 拆解执行 → 自检 → 回报龙虾 |
| 生活 | 日 / 周 / 月 | 龙虾的心跳与定时任务 | 晨报、晚间复盘、周复盘、月度 OKR；具体做什么写进龙虾的 HEARTBEAT 清单 |

Personal OS 的价值主要在生活循环，me-goals 是这一层的账本（见 5.4）。

### 5.2 记忆（OpenViking，火山云托管）

OpenViking 是火山开源的 agent 上下文数据库（AGPL-3.0），把记忆、知识检索和 skill 放在一起管。用火山云托管版，省去运维。它通过 extension 或 MCP 接入 pi 助理。

托管意味着数据上云，所以按敏感度分两级：

| 级别 | 内容 | 存哪 |
|---|---|---|
| 可上云 | src-feeds 资讯、学习笔记、事业项目上下文、一般偏好 | OpenViking 托管 |
| 只留本地 | me-mind 全部内容、src-bills 交易明细、me-life 身体数据 | 生活助理的本地记忆（待选型） |

另设一份三方可读的**公共状态**（当前目标、本周负荷、压力等级等抽象信息）。它靠龙虾转述还是放共享记忆空间，留作对比实验。

### 5.3 端到端测试与评测

每条测试剧本包含四项：用户说了什么、应该调哪些工具、跑完后数据库应该是什么状态、回复怎么打分。

- 测试程序通过 pi 的 SDK / RPC 直接驱动助理，后端连测试库副本，可以换模型、可以重放。
- 每条剧本检查三样：工具调用轨迹、数据库结果、LLM 对回复的评分。
- 例子：「今天跑了 5 公里」→ 期望调了 `log_workout`，测试库多一条运动记录，回复里没有 me-mind 的内容。
- 改 skill、改提示词、换模型时整套跑一遍。agent 改了自己的 skill 后也用这套回归自检。
- 轨迹和分数进 Langfuse（自托管在 mac-mini，trace 不出家门）。剧本来源包括我和龙虾的真实对话（脱敏后）。
- 测试程序和剧本放 agent-crew 的 `e2e/`。

### 5.4 me-goals：目标循环的账本

me-goals 现在只存 OKR、打快照、走门禁，KR 进度要我自己想起来更新，循环转不起来。改成：

1. **每个 KR 绑定一个数据来源。** 例如「本月接 1 单」绑 src-gigs，「每周运动 3 次」绑 me-life，「月支出不超过 X」绑 src-bills。
2. **周复盘时写一次 check-in。** 两个助理平时就能只读自己领域的 KR；复盘时龙虾向它们要数（各算各领域的 KR 当前值），拿到数值后由**龙虾自己**写进 me-goals 新增的 check-in 记录（日期、KR、当前值、信心、备注）。写权只在龙虾手里，读权按领域分——这是硬规则；me-goals 自己也不连别的系统。
3. **用状态定负荷。** 周复盘同时读 me-mind 的 `shared_status`（龙虾可读的抽象出口），决定下周排多少事。
4. **月末调目标。** OKR 按月出（2026-12-16 定）：龙虾按本月 check-in 的趋势起草下月 OKR，我批准后打一个新快照（me-goals 的门禁照常生效）。

## 6. 隐私边界

- **数据不出家门**：所有 SQLite / MySQL / Postgres 数据只在本机，db 文件 gitignore；Langfuse 自托管。唯一例外是 OpenViking 托管版，只放 5.2 里「可上云」级别的内容。
- **me-mind 原文只留在生活助理。** me-mind 对外的唯一出口是 `shared_status`（压力等级、领域分布、打卡天数、模板摘要）。生活助理往上交给龙虾、往公共状态写的，都只能是这个级别的抽象信息。
- **trace 也是隐私。** me-mind 相关的 trace 要么不进 Langfuse，要么只记结构不记原文，具体做法待定。
- **远程访问只走 tailnet**，不暴露到公网。

## 7. 手机 app

**接入方式：app 接龙虾，不接助理。** 保持唯一入口。

```
手机 app ──Tailscale──► mac-mini
                         Tailscale Serve（HTTPS，仅我的 tailnet）
                           └► OpenClaw Gateway 127.0.0.1:18789
                                /v1/chat/completions（OpenAI 兼容，SSE 流式）
```

依据（OpenClaw 文档）：

- Gateway 自带 OpenAI 兼容接口 `POST /v1/chat/completions`，默认关闭，配置 `gateway.http.endpoints.chatCompletions.enabled` 打开；走正常 agent 流程，Bearer token 鉴权。
- 远程访问推荐 Gateway 只监听 loopback，用 Tailscale Serve 暴露给 tailnet。不需要公网 IP 和端口转发。
- 官方也有 iOS / Android node app（含 Talk 语音模式）。iOS 版尚未公开分发，Android 可用，可作为交互参考。

**会话打通**：HTTP 接口不带 session key 时每次是新会话。app 要固定传 `x-openclaw-session-key`，和微信共用龙虾的 main session，具体 key 待在 mac-mini 上确认。

**开车场景的要求**：全程语音、免看屏幕、可打断。语音识别、语音合成、打断逻辑在 app 侧实现。多一层 agent 就多一轮模型调用，语音对延迟敏感，简单问题应由龙虾直接回答。

## 8. 仓库与运维（os-hub）

10 个仓库在 GitHub 组织 `jzj-os` 下，本地统一在 `~/Projects/jzj-os/`：

```
~/Projects/jzj-os/
├── os-hub/         # 本仓库：repos.yaml、bin/os、docs、infra
├── agent-crew/     # pi 助理（事业助理已上线）、龙虾配置、端到端测试
├── me-goals/  me-todo/  me-life/  me-mind/      # 个人数据层
└── src-feeds/ src-gigs/ src-bills/ src-we-mp-rss/  # 外部数据层
```

运维工具与规范：

- **`repos.yaml`**：服务与基础设施的唯一清单（分层、归属、端口、启动方式）
- **`bin/os`**：`status`（各仓库 git 状态）/ `doctor`（环境体检）/ `list` / `up / down`（按需起停）——开发机口径
- **`deploy/`**：mac-mini 线上一键部署（compose + `.env.example` + `bootstrap.sh` + agent 层/龙虾注入层模板 `CLAUDE-mini.md`、`lobster-rules.md`），手册见 **`docs/deploy-mac-mini.md`**（mac-mini 唯一运维入口）
- **`infra/docker-compose.yml`**：RSSHub 等开发机基础设施
- **`docs/ops.md`**：端口唯一真源、到达率、通用守则、Git 规矩、环境变量登记、故障档案——任何服务操作先查它
- **`docs/usage.md`**：口令表与龙虾 cron 模板——日常怎么用
- **`docs/deploy-log.md` + `docs/releases/`**：部署台账 + 发布单（两本账分工见 deploy-mac-mini.md §12）
- **`docs/roadmap.md`**：路线图与待定问题

**开发机与线上**：开发机按需起正在改的系统；线上 mac-mini 由我手动部署，运维窗口的 AI 按 ops.md §6 规矩 + deploy-mac-mini.md 手册操作，os-hub 不直接碰它。
