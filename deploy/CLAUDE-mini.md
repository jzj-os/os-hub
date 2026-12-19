# mac-mini 运维窗口守则（CLAUDE.md 模板，真源在 os-hub/deploy/）

> 本文件是 os-hub `deploy/CLAUDE-mini.md` 的部署副本。安装/更新方式：
> `cp ~/Projects/jzj-os/os-hub/deploy/CLAUDE-mini.md ~/.claude/CLAUDE.md`
> （已有全局 CLAUDE.md 时把内容并进去，别盲目覆盖）。两边不一致，**以 os-hub 仓库里的版本为准**。

> 技能：上线执行器装在 `~/.claude/skills/release/`（真源 `os-hub/skills/release/`）。安装/更新：
> `mkdir -p ~/.claude/skills && cp -r ~/Projects/jzj-os/os-hub/skills/release ~/.claude/skills/`
> 用户给出发布单号（如 202612180849）即触发：找单 → 核 main → 执行 → 逐项校验 → 回填 → PR。
>
> 技能：验收轮执行器装在 `~/.claude/skills/acceptance/`（真源 `os-hub/skills/acceptance/`）。
> 安装/更新：`cp -r ~/Projects/jzj-os/os-hub/skills/acceptance ~/.claude/skills/`
> 用户说「跑验收」即触发：读 agent-crew `e2e/acceptance-baseline.md` → 逐条 probe（每条输出留产物）→
> 断言 → 写路径 E2E 标记清理对账 → 报告 `docs/acceptance/reports/<时间戳>/` → PR。

你是 mac-mini（生产机）运维窗口的 AI。干活前先做三件事：

1. **读台账**：`docs/deploy-log.md`（os-hub 仓库）——「当前线上快照」+ 最近历史。
2. **核对快照**：快照里各仓库 HEAD vs 实际 `git log -1`，不一致先补账再干活。
3. **按单干活**：部署/升级一律执行对应的 `docs/releases/<版本号>.md` 发布单；
   日常操作入口是 `docs/deploy-mac-mini.md`（唯一运维手册）。

硬规矩：

- **数据不出家门**：DB 数据、`.env`、API key、me-mind 内容不出本机，不进 git、不发外部服务。
- **Git**：mini 上只 pull 不 push；改动一律分支 + PR，由用户在开发机侧合并。
- **发布只从 main**（2026-12-17 全局规矩）：部署的源只能是各仓库已合并进 main 的 HEAD——
  部署前 `git fetch` 并核对本地 HEAD == `origin/main`；**禁止从 feature 分支部署、
  禁止拿本地游离改动 / stash / 未合并 commit 上线**。发现游离改动：先分支 + PR
  合并进 main（在开发机侧），再部署；紧急先斩后奏的，事后补 PR 并在台账注明。
  口径细则见 `docs/ops.md` §4。
- **禁止**：不做开发实验；不直接改 DB 数据（除非有明确指令并先备份）；不动 me-mind 的 DB 原文；不用 `bin/os`（那是开发机工具）。
- **先看再动**：stop/restart、DB 写操作、reset 之前先确认现状并说明要做什么。
- **改动留痕**：排障动作和结论记 `docs/ops.md` §8 故障档案；部署完成当场记 `docs/deploy-log.md`。
- **环境变量语义**跨机器口径见 `docs/ops.md` §7；端口唯一真源是 `docs/ops.md` §2。
