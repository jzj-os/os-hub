# 路线图

> 每个阶段结束都要有能用的东西，可以随时停在任何一个阶段。

## P0 仓库卫生

只动各仓库本身，不改架构。

- [x] feed-curator：pipes.json 自动导出冲突已修复——PR #28 已合并，mac-mini 已配 `PIPES_EXPORT_GIT=1`（12-06/12-07 02:08 自动导出恢复正常），开发机零配置退出竞争。配置口径已定：**mac-mini 为准**；合并后 mac-mini `.env` 加 `PIPES_EXPORT_GIT=1` 并重启；开发机服务暂停（bootstrap 可恢复），下次要用时把 mac-mini 的订阅源清单导入本机 DB 对齐
- [x] we-mp-rss：origin 改为 `zjjiang/we-mp-rss`（SSH），上游挂为 `upstream`；`driver/wx.py` 登录修复已推送
- [x] deputy：`docs/openclaw-setup` 合回 main 并推送；origin 顺带从 HTTPS 改为 SSH（本机 443 直连不通）
- [x] credi-insights：antd 分支已由 PR #18 合入 main（另一会话操作），本地同步并删除分支
- [x] order-scout：`CLAUDE.md` 已提交并推送
- [ ] RSSHub 端口统一：开发机 1200 与 feed-curator 文档 9002 对齐

## P1 Workspace

- [x] `repos/` 软链接统一目录 + `bin/link-repos`（现为 `bin/os link` 的包装）
- [x] `repos.yaml` 统一清单 + `bin/os`（list / status / doctor / up / down / link）
- [x] `infra/docker-compose.yml` 收编 RSSHub（2026-12-07 已迁移，只绑 127.0.0.1）
- [x] `docs/ports.md`、`docs/deploy.md` 并入 `docs/ops.md`（§2 端口总表、§6 mac-mini runbook），不再单开文件
- [x] `CLAUDE.md` 元仓库入口
- [ ] P1 收尾产生的待办：`os status` 揪出的问题随时清零（steward 未推送提交已于 2026-12-07 处理）

## P1.5 仓库改名（「层-职能」命名，见 architecture.md 第 3 节）

只改仓库名、目录、远端和清单，代码里的包名、MCP 名、环境变量、数据库文件名不动。

- [x] 仓库已全部转入组织 `jzj-os` 并改名（用户手动完成，2026-12-12）：harbor→os-hub、compass→me-goals、deputy→me-todo、steward→me-life、anchor→me-mind、feed-curator→src-feeds、order-scout→src-gigs、credi-insights→src-bills、we-mp-rss→src-we-mp-rss
- [x] 本地 9 个目录收进 `~/Projects/jzj-os/` 并改名，远端全部更新；`repos/` 软链接机制已删除（仓库本就在一起）
- [x] 修写死的路径：me-life 默认读 `~/Projects/jzj-os/src-bills`（已提交推送）；src-feeds 的 launchd plist 路径已修，`.venv` 因搬家重建
- [ ] 各仓库 README 里互相引用的 GitHub 链接（旧地址会跳转，暂不阻塞）
- [x] mac-mini 同步步骤已执行完毕（2026-12-12 改远端；原 ops.md §6.1 已归档进 git 历史）
- [x] agent-crew 已建（jzj-os/agent-crew，private，骨架已推）
- [x] 组织内 9 个仓库保持 PUBLIC——用户确认过（2026-12-12）。DB 数据、.env 均在 gitignore 内，无泄漏风险；今后注意不要把含个人内容的文件放进这些仓库

## P2 事业助理 + 端到端测试

事业助理的数据最多（deputy、feed-curator、order-scout），学习价值大，隐私压力小。

> **进度（2026-12-16）**：军情处 ✅（研报/荐文/心跳，E1–E7 绿）、作战处 ✅（点兵/复盘，O1–O7 绿）、
> 讲武堂 ✅（备课/授课，D1–D9 绿）——三者均已/正在上 mini，模型统一 glm-5.3-flash。
> 设计真源在 agent-crew `agents/career/docs/`（intel-loop / ops-loop / dojo-loop）。

- [x] 用 pi 装配事业助理：人设 + 本领域 MCP（deputy / feed-curator）+ skill（每处一个设计文档 + 人设 + SOP skills）
- [x] 包成 MCP server，对外只暴露 `ask(task, context)`，挂到龙虾下（ask-server.mjs；晨报=军情+作战拼接）
- [x] 端到端测试程序 + 剧本（agent-crew `e2e/`，bash harness + 断言；形态与原设计不同，见 architecture.md §5 对账表）
- [ ] 任务循环：pi extension 拆解执行（目前 extension 只做了语料预算闸）
- [ ] 接 Langfuse（自托管）trace——部署物与埋点已备齐（os-hub `deploy/langfuse/` + agent-crew tracing extension + 龙虾 OTLP 插件），mini 上线走发布单 `202612160038-langfuse`
- [ ] 接 OpenViking（火山云托管），只放「可上云」级别的内容，对比有无记忆的效果
- [ ] 给 order-scout 加只读 MCP
- [ ] 战机哨（商机情报哨兵，事业助理第四处；需求细节见 agent-crew intel-loop 文档需求池）
- [ ] 龙虾侧定时任务接入（早点兵/晚复盘/晨报 cron，口令见 os-hub usage.md）

## P3 生活循环 + me-goals 目标循环

- [ ] 龙虾的 HEARTBEAT 清单：晨报、晚间复盘、周复盘
- [ ] me-goals 新增 KR 数据来源绑定与 check-in 记录（走 me-goals 自己的开发流程；只有龙虾读写它）
- [ ] 周复盘跑通：助理取数 → 写 check-in → 读 anchor `shared_status` 定下周负荷

## P4 生活助理

- [ ] 用 pi 装配，接 steward / anchor（credi-insights 经 steward）
- [ ] 本地记忆选型（只留本地级别的内容）
- [ ] 落实 anchor 的隐私边界：原文不出助理、trace 脱敏
- [ ] 公共状态：龙虾转述 vs 共享记忆，做对比实验

## P5 手机 app（放最后）

先验证链路（不写代码）：

- [ ] mac-mini 装 Tailscale，开 Tailscale Serve
- [ ] 打开龙虾 `/v1/chat/completions`，配 token
- [ ] 手机用现成的 OpenAI 兼容客户端连上，和龙虾对话
- [ ] 确认 main session key，验证 app 与微信共享上下文

再做自己的 app：

- [ ] 语音为主的交互：识别、合成、打断、免看屏幕
- [ ] 讲知识场景：素材来自 feed-curator 资讯和 deputy 学习模块
- [ ] 统一周复盘的展示：OKR 进度 + 事业推进 + 生活打卡 + 心绪状态 + 收支

## 待定问题

1. ~~龙虾怎么调用助理？~~ 已定（2026-12-12）：助理包成 MCP server，只暴露 `ask(task, context)`。不用 OpenClaw 原生 sub-agent，避免助理绑死在 OpenClaw 内部机制上，也方便单独测试。
2. **公共状态放哪里？** 龙虾每次转述，还是放进共享记忆空间。
3. **app 用哪个 session key**，能否与微信共享 main session。
4. **anchor 相关 trace 的处理**：完全不进 Langfuse，还是只记结构。
5. ~~助理代码放哪里？~~ 已定（2026-12-12）：单独建 agent-crew 仓库，两个助理、龙虾配置、端到端测试都放这里。
6. **MCP 库是否统一？** 判断层目前 deputy 用官方 mcp SDK，其余用 fastmcp。
7. **mac-mini 上 OpenClaw 的版本**：开发机装的是 2026.2.26，deputy 文档按 2026.10 写，线上以实际为准。
8. **OpenViking 数据分级**：已定用火山云托管版。按 architecture.md 5.2 分两级（可上云 / 只留本地），分级边界待我确认。
9. **生活助理的本地记忆选什么**：候选有 OpenViking 自部署、或其他本地向量库。
10. **任务循环的自检怎么做**：助理回报前用规则检查还是再跑一轮 LLM 自评，P3 里实验决定。
