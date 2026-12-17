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

- `docs/architecture.md`：整体架构（龙虾指挥 + 两个 pi 助理 + me-/src- 两层）、分层规则、Agent 设计、隐私边界
- `docs/usage.md`：使用手册——口令表（晨报/点兵/复盘/备课/上课）、龙虾 cron 模板，日常怎么用看这里
- `docs/ops.md`：**运维规范**——端口服务总表、Git 规矩（me-todo / src-feeds 禁止直接 push main）、环境变量登记、故障档案。任何服务操作 / 排障先查这里
- `docs/deploy-mac-mini.md` + `deploy/`（compose、.env.example、bootstrap.sh、CLAUDE-mini.md / lobster-rules.md 注入层模板）：mac-mini 线上一键部署，运维窗口 AI 以它为准（手册+台账是 mini 唯一运维入口，ops.md §6 只立规矩）
- `docs/loops.md`：全部 loop 的归属（系统级 / Agent 级 / 模块级）与状态大表；`docs/loop-architecture.md`：同一套 loop 的功能视角（Goal / Task / Event Bus / Patrol / Learning）
- `docs/roadmap.md`：路线图与待定问题
- `docs/backlog.md`：需求池——已确认方向、尚未立项的需求；有新想法先记这里

## 在这个仓库工作的规矩

- 服务与仓库清单的唯一来源是 `repos.yaml`；运维入口是 `bin/os`（list / status / doctor / up / down）
- 子仓库的改动一律在子仓库自己的仓库里提交，遵循它自己的 CLAUDE.md 规矩
- **所有仓库（含 os-hub 自身）一律分支 + PR，禁止直接 push main**（2026-12-12 用户定的全局规矩），PR 由用户合并。约定式 commit message
- **发布一律从 main**（2026-12-17 用户定的全局规矩）：任何部署（mini / 开发机 / 容器）的源只能是各仓库**已合并进 main 的 HEAD**——禁止从 feature 分支部署、禁止拿本地游离改动或未合并 commit 上线。部署前核对本地 HEAD == origin/main；发现游离改动先走分支 + PR 合并，再部署（先例：2026-12-17 mini 本地 tweak → PR #16）。细则见 `docs/ops.md` §4
- 端口、部署方式、环境变量、仓库改名有变化时，同步更新 `docs/ops.md`（各 AI 都以它为准）
