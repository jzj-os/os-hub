# 战机哨 RL 数据源部署设计

2026-12-27：**代码已实现并测试，尚未合并 main、尚未部署**（三个仓库各在 `feat/rl-monitor` 分支）。仓库分工见 src-gigs/docs/design/10-rl-monitor.md 和 agent-crew/agents/career/docs/rl-monitor.md。

### 3. os-hub 记录部署与跨机边界

更新 `os-hub/docs/architecture.md` 和部署说明，记录只读工具、采集机、同步目录和排障流程。现有 repos.yaml 已登记 src-gigs 的 server，启动它不能代替 worker。仅在需要统一管理 worker 时调整启动清单。龙虾入口保持不变，晨报和主动推送作为后续集成。

- 本机 MacBook 运行浏览器、src-gigs worker 和数据库。每批结束原子替换 `~/Library/Application Support/RLMonitor/latest.json`，含最近完整列表、最近尝试结果、栏目成功时间和最近 7 天脱敏事件。同机 MCP 直接读取。历史超过覆盖范围时提示。
- 仓库文档将龙虾部署到 Mac mini，实际运行位置待核实。若分机且已有授权 SSH 通道，用 SFTP 同步脱敏快照至 mini 的 `~/.local/share/rl-monitor/latest.json`，先写临时文件，再原子替换，拒绝旧版本覆盖。mini 安装 src-gigs 的 MCP 构建产物，通过 RL_MONITOR_SNAPSHOT 指向副本。无需复制浏览器、数据库或登录凭据。断线报告过期。没有通道先交付同机模式。
- `/Users/jiangzhijian/Workspace/rl/` 保留需求与原始台账，运行时无依赖。禁止将台账、账号或真实页面提交到上述仓库。

### 分批交付

1. 先约定 JSON 样例和 query_rl 契约。在 src-gigs 用两站模拟数据验证 MCP，agent-crew 可同时接入同一份样例。验收“RL巡检”进入军情处、裸“巡检”进入系统巡检、晨报和点兵不受影响。
2. 在 src-gigs 接通两站手动采集，核对浏览器、数据库、MCP、Career 四处的项目 ID 与时间一致。实测登录过期不会误报空集，再开启定时。
3. 完成其余站点和 Edge 验证，按部署情况接入 mini。最后更新 os-hub 部署记录和回滚步骤。回滚时先停 RL 调度，再移除工具挂载和专用路由，保留历史数据。

## 首次联调检查

- 开发机只读勘测时 lsof 未显示 9222、5432、3100 监听。不能据此判定平台登录态、PostgreSQL 其他端口或 mini 状态。启动前按实际配置核对。
- src-gigs 的 browser-manager 支持独立 profile 和外部 CDP。现有 profile 默认按来源分目录，同站多账号需要补账号隔离。禁止复制用户默认 profile、开放公网调试端口或接管已有工作页。
- 先用模拟快照检查工具，再用真实两轮比对项目 ID、栏目时间、登录状态和误报。记录浏览器类型、分页完整性与通知已读副作用。未验证的站点不启用。
- 部署仅使用已合并 main。确认 worker 运行、同步新鲜、无真实凭据进入日志。故障时保留最新快照并标明过期，停调度后验证普通巡检未受影响。

## 实现状态（2026-12-27）

| 仓库 | 已完成 | 验证 |
|---|---|---|
| src-gigs | 快照契约与 `query_rl` 只读 MCP；账号绑定 / 栏目状态 / 条目 / 事件 / 提醒的持久化与变化判定；原子导出（一致性读取、跨进程锁、体积与数量上限）；采集框架（列表读取、单账号检查、按站点 × 账号隔离的浏览器入口）；TalentsAI 与晓天睿士适配器（未登录一侧已核实）；pg-boss 接入与默认关闭的调度；CLI | 全量测试与覆盖率通过（见 PR） |
| agent-crew | `intel-rl-monitor` Skill、人设修订、`ask-server` 路由、工具隔离、本机 `.pi/mcp.json` 注册 `gigs`、E2E 套件 R1–R7 | 路由 17 项 + 数据层 + agent 层（真实 pi）全部通过，43 项断言 |
| os-hub | 本文件及架构、运维、部署、使用手册的对应条目 | — |

部署步骤、排障与回滚见 deploy-mac-mini.md §14。

本机现状（2026-12-28，开发机）：

- 开发库已执行迁移（只加表 / 加列）；已绑定账号 TalentsAI、晓天睿士、朗慧，调度全部关闭。
- **朗慧已可采集**：项目列表公开可读，不需要登录；默认位置已有真实快照（12 条，开放报名 7 条）。
- 本机事业助理的 `gigs` 已指向真实快照；真实提问「RL巡检，现在有什么能接？」能得到朗慧的当前可接项目，并如实说明其余平台没有数据。
- 开发机没有常驻 worker，快照 30 分钟后会被判为过期（助理会提示）。刷新：`pnpm cli rl:check`；要持续新鲜需开启调度（`pnpm cli rl:schedule <site> on`）并让 worker 运行。
- CLI 现在会自动加载仓库根目录的 `.env`，不需要先导出环境变量。

未完成（需要负责人参与）：

1. **两站登录后的现场核对**：TalentsAI、晓天睿士的项目大厅、通知列表、账号识别点只在登录后可见。步骤：`pnpm cli rl:login talents_ai --wait`（晓天睿士同理）由本人登录 → 告知实现者 → 依据真实页面补齐适配器。在此之前这两站只报告「未登录」，读不到项目。
2. **另外五站**（焱云、一面千识、字节专家平台、ExpertHub、文德数慧）：已登记适配器并核实未登录一侧，登录后的页面待核对。文德数慧的 Edge 已在本机验证可启动。
3. **跨机同步**（龙虾在 mini 时）：已交付同机模式与 MCP 的 `RL_MONITOR_SNAPSHOT` 指向副本的方式；SFTP 同步脚本未实现（没有授权 SSH 通道时按设计先交付同机）。
4. 开发机上 `run.sh` 默认的智谱模型 key 已失效（接口 401）；验证是用 `CAREER_MODEL_ARGS="--provider deepseek --model deepseek-flash"` 跑的。
