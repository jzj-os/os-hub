# Personal OS 架构说明

> 状态：v0.1 草案（2026-12-05），由架构讨论整理而来。标注「待定」的地方见 [roadmap.md](roadmap.md#待定问题)。

## 1. 定位与目标

Personal OS 是我一个人用的个人操作系统，覆盖目标、事业&金钱、生活&健康三个领域。

现在有 8 个子系统，各自独立成仓库。这一轮要解决两个问题：

- **开发管理乱**：8 个仓库、4 种存储、多个端口，切来切去记不住状态。harbor 作为 workspace 统一管理。
- **想系统地学 agent**：组里在用 pi 框架做 agent 开发，配套的记忆（OpenViking）、评测（Langfuse）我想真正学会。Personal OS 的 agent 层就是练手场：有真实的工具、真实的记忆需求、真实的对话数据。

另一个产品目标：做一个手机 app，在地铁上、开车时像私人助理一样讲知识、做交互，弥补微信只有文字的单调。

## 2. 整体架构

```
交互层      微信                         手机 app（语音为主）
              └──────────────┬──────────────┘
                             ▼
入口层      龙虾 OpenClaw（mac-mini）
            唯一的对话入口 · 目标管理（直接用 compass）· 分派任务 · 跨领域权衡
                    ┌────────┴────────┐
                    ▼                 ▼
助理层      事业助理（pi）        生活助理（pi）
            独立人设/记忆/评测    独立人设/记忆/评测
                    │                 │
                    ▼                 ▼
能力层      deputy                steward
            order-scout           credi-insights
            feed-curator          anchor
              └ we-mp-rss / RSSHub
```

核心原则：

- **只有一个对话入口。** 我只和龙虾说话，不直接面对两个助理。这样不会出现「微信里说过的事，app 不知道」这种两个大脑的割裂。
- **龙虾管目标，助理管领域。** 目标天然跨领域，放在最上层；助理只管自己那一块，工具少、提示词聚焦。
- **龙虾不替换。** 龙虾本身就是基于 pi 的产品（OpenClaw 依赖 `@mariozechner/pi-agent-core` 等包），我自己的助理也基于 pi（1.0，`@earendil-works/*`），技术栈一致，龙虾可以当成学习对照。
- **能力层不调 LLM。** compass / deputy / steward / anchor 是纯逻辑后端，「听懂」都在 agent 侧。数据源层（feed-curator、credi-insights、order-scout）内部可以有 AI，用于采集和解析。

## 3. 系统清单

端口为开发机与仓库文档中的口径，线上 mac-mini 的实际端口以部署为准。

| 系统 | 归属 | 类型 | 栈 | 存储 | 看板端口 | MCP |
|---|---|---|---|---|---|---|
| compass | 龙虾 | 判断/记录 | Py + FastAPI + fastmcp | SQLite | 8902 | stdio |
| deputy | 事业助理 | 判断/记录 | Py + FastAPI + 官方 mcp SDK | SQLite | 8899 | stdio |
| order-scout | 事业助理 | 数据源 | TS pnpm monorepo + Prisma | Postgres | 3100 | 无 |
| feed-curator | 事业助理 | 数据源 | Py 3.14 + 官方 mcp SDK | MySQL | 9003 | HTTP |
| we-mp-rss | 事业助理（经 feed-curator） | 数据源 | Py（上游 fork） | MySQL | 9001 | 无 |
| steward | 生活助理 | 判断/记录 | Py + FastAPI + fastmcp | SQLite | 8901 | stdio |
| credi-insights | 生活助理（经 steward） | 数据源 | Next.js + Prisma | MySQL | 3000 | stdio |
| anchor | 生活助理 | 判断/记录 | Py + FastAPI + fastmcp | SQLite | 8903 | stdio |

基础设施（不属于任何仓库）：

| 组件 | 用途 | 开发机 | 备注 |
|---|---|---|---|
| RSSHub | feed-curator 的 RSS 桥接 | Docker 容器 `rsshub`，1200 | feed-curator 文档写的 9002，两边口径待统一 |
| MySQL | feed-curator / we-mp-rss / credi-insights | brew，3306 | |
| Postgres | order-scout | brew，5432 | |
| Chrome 调试浏览器 | order-scout 采集复用 CDP 会话 | 9222，手动开 | |

## 4. 分层与调用规则

1. **助理之间不直接通信。** 跨领域的问题（例如「这周状态差，这个单要不要接」）由龙虾分别问两个助理，再自己权衡。
2. **判断层之间不直连。** compass / deputy / steward / anchor 互相不调用。
3. **判断层可以调用本领域的数据源层。** 已有的直连都符合这条：deputy → feed-curator（HTTP）、steward → credi-insights（MCP stdio）、feed-curator → we-mp-rss（HTTP）。
4. **每条跨系统调用只有一个出口模块。** 沿用 deputy `services/curator.py` 的做法：集中封装、统一错误转译、下游不可用时降级。
5. **门禁规则**：会改动「真源」的写操作（项目状态、OKR）走提议 → 我批准；记录型数据（打卡、饮食、情绪）直接写入。目前 deputy 与 compass 各有一份门禁实现，等第三个系统需要时再抽成公共代码。

## 5. 记忆与评测

两个助理是我学习 agent 的主战场，记忆和评测要从一开始接进去。

**记忆（OpenViking，待评估）**

- 每个助理有自己的私有记忆空间，存领域内的长期上下文。
- 另设一份三方可读的**公共状态**：当前目标、本周负荷、压力等级等抽象信息，避免每次都靠龙虾转述。
- 公共状态靠龙虾转述还是放共享记忆空间，是一个值得做对比实验的设计点。

**观测与评测（Langfuse，自托管）**

- 部署在 mac-mini 上，所有 trace 不出家门。
- 每个助理有独立的评测集，来源是我和龙虾的真实对话（脱敏后）。
- 评测的对照组是龙虾：同一个问题，助理答得是否比龙虾直接调工具更好。

## 6. 隐私边界

- **数据不出家门**：所有 SQLite / MySQL / Postgres 数据只在本机，db 文件 gitignore；Langfuse 与记忆库自托管。
- **anchor 原文只留在生活助理。** anchor 对外的唯一出口是 `shared_status`（压力等级、领域分布、打卡天数、模板摘要）。生活助理往上交给龙虾、往公共状态写的，都只能是这个级别的抽象信息。
- **trace 也是隐私。** anchor 相关的 trace 要么不进 Langfuse，要么只记结构不记原文，具体做法待定。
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

## 8. Workspace（harbor 仓库本身）

8 个仓库原地不动（都在 `~/Projects/` 下），harbor 只做管理层。

**统一目录：`repos/`。** harbor 下的 `repos/` 用软链接把 8 个仓库挂在一起，在 harbor 里就能看到、搜到、操作全部子系统。软链接不进 git（`.gitignore` 忽略），换机器后跑 `bin/link-repos` 重建。

```
harbor/
├── repos/                 # 软链接，不进 git
│   ├── compass -> ~/Projects/compass
│   ├── deputy  -> ~/Projects/deputy
│   └── ...（共 8 个）
├── bin/link-repos         # 建立/修复软链接
└── docs/
```

已验证：git、uv、pnpm 通过链接正常工作（命令实际运行在原仓库路径下）；`grep -r` 能跨链接搜索。注意 `find` 和 ripgrep 默认不跟随软链接，分别要加 `-L` 和 `--follow`。

为什么不用 git submodule：submodule 会把每个仓库锁在某个提交上，日常在子仓库里提交后还要回 harbor 再提交一次指针，太别扭。软链接零成本，随时可删。

计划中的其他内容：

| 文件 | 作用 |
|---|---|
| `repos.yaml` | 子系统清单：路径、远端、分层、归属助理、端口、启动命令、依赖的基础设施；开发机与线上分开记录 |
| `bin/os` | `os status`（所有仓库的分支、改动、是否已推送）、`os up/down <系统>`（按依赖起停）、`os doctor`（检查端口、数据库、源地址） |
| `infra/docker-compose.yml` | 开发机基础设施：先收 RSSHub |
| `docs/ports.md` | 端口登记表 |
| `docs/deploy.md` | 线上 mac-mini 的手动部署备忘（不做自动化部署） |
| `CLAUDE.md` | 让在 harbor 里开的 Claude Code 看得到全局 |
| `agents/` | 事业助理、生活助理的代码（暂定放这里，待定） |

**开发机与线上的区别**：开发机按需起正在改的系统；线上 mac-mini 由我手动部署，harbor 不直接操作它。
