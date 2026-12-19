# os-hub · Personal OS 管理仓库

os-hub（GitHub 组织 `jzj-os`，本地 `~/Projects/jzj-os/`）是 Personal OS 的管理层：统一管理同组织下的子系统仓库、架构真源与运维规范。业务逻辑都在子仓库里，os-hub 不写业务代码。

## 仓库布局（层-职能命名，见 docs/architecture.md 第 3 节）

| 前缀 | 含义 | 仓库 |
|---|---|---|
| os- | 管理层 | 本仓库 |
| agent- | agent 层 | agent-crew（两个 pi 助理、龙虾配置、端到端测试） |
| me- | 个人数据层（关于我的事实） | me-goals（写权归龙虾，读权分领域）/ me-todo / me-life / me-mind |
| src- | 外部数据层（以读为主） | src-feeds / src-gigs / src-bills / src-we-mp-rss |

改名对照：compass→me-goals、deputy→me-todo、steward→me-life、anchor→me-mind、feed-curator→src-feeds、order-scout→src-gigs、credi-insights→src-bills、we-mp-rss→src-we-mp-rss。**只改了仓库名**：代码里的包名、MCP 名、环境变量（如 `STEWARD_DB`）、数据库文件名暂未改。

## 文档地图（动手前先读相关章节）

**长期真源（内容只能有一份，改这里）**

| 路径 | 内容 | 谁读 / 何时读 |
|---|---|---|
| `docs/architecture.md` | 整体架构：龙虾指挥 + 两 pi 助理 + me-/src- 两层、分层规则、隐私边界 | 动架构前 |
| `docs/usage.md` | 使用手册：口令表（含全部路由词）+ 龙虾 cron 模板 + 维护规矩 | 日常使用 / 加口令配 cron |
| `docs/ops.md` | **运维规范**：端口总表、Git 规矩（含「发布只从 main」）、环境变量登记、故障档案 §8 | 任何服务操作 / 排障先查 |
| `docs/deploy-mac-mini.md` | mac-mini 部署手册（§12 发布单机制、§13 台账机制） | 部署 / 运维窗口 |
| `docs/loops.md` | loop 归属（系统级/Agent 级/处）与状态大表、里程碑、决策记录 | 讨论 loop 先看这份 |
| `docs/loop-architecture.md` | loop 功能机制（Goal/Task/Event Bus/Patrol/Learning）——**只讲机制**，归属与状态以 loops.md 为准 | 改 loop 机制时 |
| `docs/roadmap.md` | 阶段路线图（P0–P4；P0–P3 已完成，历史看 deploy-log） | 排期时 |
| `docs/backlog.md` | 需求池：已确认方向、未立项；新想法先记这里 | 有新想法 |

**部署记录体系（上线单 → 验收单 → 台账，互链）**

| 路径 | 内容 | 时机 |
|---|---|---|
| `docs/releases/<YYYYMMDDHHMM>-<slug>.md` | **上线单**：部署指令 + 验证清单 + **执行结果回填**（自包含，给运维窗口 AI） | 每次部署前出单，执行后回填 |
| `docs/acceptance/<YYYYMMDD>-<slug>.md` | **验收单**：人工验收清单（一次性，验收完删除）；头部链接对应上线单 | 大版本上线后人工过一遍 |
| `docs/acceptance/reports/<YYYYMMDDHHMM>/` | **验收报告**：mini 验收轮（skill `acceptance`）产出——report.md + 每条指令完整输出产物。**留存不删**；基准真源在 agent-crew `e2e/acceptance-baseline.md` | 每次跑验收轮 |
| `docs/deploy-log.md` | 台账：「当前线上快照」+ 历史条目（新在上）。**mini 运维 AI 干活前必读** | 每次部署完成当场记 |

**注入层（mini 上的规矩副本，真源在本仓库 deploy/，改完必须同步到 mini）**

| 路径 | 内容 |
|---|---|
| `deploy/CLAUDE-mini.md` | mini 运维窗口 AI 的守则（安装为 mini `~/.claude/CLAUDE.md`） |
| `deploy/lobster-rules.md` | 龙虾 SOUL.md 硬规矩（追加段） |
| `skills/` | Claude Code 技能真源（如 release 上线执行器），安装到 mini `~/.claude/skills/` |
| `deploy/` 其余 | compose / .env.example / bootstrap.sh 等部署物料 |

## 什么内容写到哪（决策表）

| 要写的内容 | 写到哪 |
|---|---|
| 新口令 / 新 cron / 使用方法变化 | `docs/usage.md` 口令表 + cron 表（两处都更） |
| 端口 / env / 服务变化 | `docs/ops.md` 对应节 |
| 新 loop 立项 / 状态变化 | `docs/loops.md` 状态大表 + 里程碑 |
| loop 机制设计变化 | `docs/loop-architecture.md` |
| 要部署一个功能 | 新建 `docs/releases/<YYYYMMDDHHMM>-<slug>.md`（自包含单） |
| 部署完成 | 回填发布单「执行结果」+ `deploy-log.md` 快照与历史各一条 |
| 排障结论 / 事故 | `docs/ops.md` §8 故障档案 |
| 新想法（未立项） | `docs/backlog.md` |
| 排期确认（立项） | `docs/roadmap.md` 对应阶段 |
| 给 mini AI / 龙虾的新规矩 | `deploy/CLAUDE-mini.md` / `deploy/lobster-rules.md`（真源），同步 mini 副本 |
| 给 mini AI 的新技能（自动化流程） | `skills/<name>/SKILL.md`（真源），同步 mini `~/.claude/skills/` |
| 人工验收单 | `docs/acceptance/<YYYYMMDD>-<slug>.md`，头部链接对应上线单，验收完删除 |
| 线上验收轮报告 + 逐条产物 | `docs/acceptance/reports/<YYYYMMDDHHMM>/`（report.md + NN-口令.txt）；跑什么以 agent-crew `e2e/acceptance-baseline.md` 为准 |
| 其它临时任务清单 | `docs/` 根下带日期命名，完成即删 |
| 长期可视化图 | `docs/assets/` |

**纪律**：同一内容只允许一份真源，其它地方引用；临时文件（acceptance 类）完成后删除；发布单与台账是部署的唯一记录，不许口头交接。

## 在这个仓库工作的规矩

- 服务与仓库清单的唯一来源是 `repos.yaml`；运维入口是 `bin/os`（list / status / doctor / up / down）
- 子仓库的改动一律在子仓库自己的仓库里提交，遵循它自己的 CLAUDE.md 规矩
- **所有仓库（含 os-hub 自身）一律分支 + PR，禁止直接 push main**（2026-12-12 用户定的全局规矩），PR 由用户合并。约定式 commit messag；**2026-12-18 起进一步明确：合并到 main 必须由用户本人点击执行，AI 一律不调用 merge**（包括 `gh pr merge`；AI 开完 PR 即停，可在回执里给 PR 链接提醒用户）。约定式 commit message
- **发布一律从 main**（2026-12-17 用户定的全局规矩）：任何部署（mini / 开发机 / 容器）的源只能是各仓库**已合并进 main 的 HEAD**——禁止从 feature 分支部署、禁止拿本地游离改动或未合并 commit 上线。部署前核对本地 HEAD == origin/main；发现游离改动先走分支 + PR 合并，再部署（先例：2026-12-17 mini 本地 tweak → PR #16）。细则见 `docs/ops.md` §4
- 端口、部署方式、环境变量、仓库改名有变化时，同步更新 `docs/ops.md`（各 AI 都以它为准）
