---
name: jzj-os-req
description: jzj-os 工程需求生命周期协调器。仅当用户明确提到 jzj-os，或当前位于 jzj-os 需求管理工作区且 REQ-xxx 能在 os-hub/docs/backlog.md 中匹配时，用于「需求入池、立项、收尾、清理」：维护需求真源，按约定创建和管理 Orca 工作区。裸 REQ-xxx 或项目语境不明确时先确认项目，绝不套用到 htinns、puhua 等其他项目。
---

# jzj-os 需求生命周期（jzj-os-req）

协调 jzj-os 工程需求的四个阶段：**入池 → 立项 → 收尾 → 清理**。
需求真源是 `os-hub/docs/backlog.md`；Orca 操作遵循 `orca-cli` 技能。

## 适用边界

- 仅管理 jzj-os 的工程迭代，不记录个人、商业或副业事项。
- 用户只说「加个需求」「立项」且项目不明确时，先确认属于哪个项目，不写文件、不调用 Orca。
- 一个 REQ 对应一个 Orca 工作区；不同需求不共用分支。
- 写仓库一律分支 + PR；AI 不直推 main、不合并 PR。
- 创建工作区、启动 Agent、删除工作区均为需用户确认的动作。

## 通用发现与核对

1. 运行 `orca skills get orca-cli`，遵循当前 Orca 版本指南。
2. 运行 `orca project list --json`，按 `displayName == "jzj-os"` 找项目：
   - 唯一命中：使用返回的 `id`，不得写死本机 ID。
   - 零条：停止，报告 jzj-os 项目未加入或未完成 setup；不猜 ID、不创建工作区。
   - 多条：列出每条的 ID、来源路径与 host，请用户选择。
3. 在 os-hub 执行 `git fetch origin --prune`；只有成功后才读取 `origin/main:docs/backlog.md`。编号、状态、命名均以该版本为准。
4. 使用 Orca 返回的精确 worktree selector；不得自行拼接 selector。

## 1. 入池

适用：记录新想法，状态为 `待立项`。

1. 和用户聊清一句话需求、动机、边界与待定项。
2. 在已 fetch 的 `origin/main:docs/backlog.md` 中取最大 REQ 编号 + 1，补零三位。
3. 展示完整条目草稿，用户确认后再次 `git fetch origin --prune` 并重读 `origin/main:docs/backlog.md`；如果编号已被占用，重新编号并请用户确认。确认后再写：

```markdown
## REQ-00X · 标题

- **日期**：YYYY-MM-DD
- **状态**：待立项
- **工作区 / 分支**：
- **需求一句话**：

### 动机

### 边界与待定
```

4. 从刚 fetch 的 `origin/main` 显式创建 os-hub 分支 `docs/req-00X-backlog`（等价于 `git switch -c docs/req-00X-backlog origin/main`），提交、push、开 PR，然后停下等待用户合并；不得从当前功能分支切出。

## 2. 立项

适用：选择已进入 main 且状态为 `待立项` 的 REQ。

### 命名

| 项 | 格式 | 示例 |
|---|---|---|
| 工作区 | `REQ-<编号> <YYYYMMDD> <简述>` | `REQ-005 20261228 门禁框架` |
| 分支 | `<type>/req-<编号>-<简述>` | `feat/req-005-gate-framework` |

- 日期为立项日，只放工作区名。
- `type` 取 `feat`、`fix`、`chore`、`docs`；分支名使用小写 ASCII。
- 显式使用 `--branch` 和 `--base-branch origin/main`，不继承主 checkout 的功能分支。
- 所有需求工作区都包含 `os-hub`，以便 Agent 读取 REQ 真源；再加入实际受影响的成员仓。
- 创建前对每个选中的成员仓执行 `git fetch origin --prune`；任一失败就停止，不使用过期基线。
- REQ 默认是独立需求，使用 `--no-parent`；只有用户明确要求关联父工作区时，才改用 Orca 返回的精确 parent selector，并在确认计划中显示。

### 创建前确认门

先根据代码与需求判断受影响仓库；无法确定时询问。展示以下计划并等待确认：

```text
REQ：REQ-005
工作区：REQ-005 20261228 门禁框架
分支：feat/req-005-gate-framework
成员：os-hub、me-todo
基线：origin/main（已逐仓 fetch）
父工作区：无（独立需求）
Agent：启动 Claude / 暂不启动
```

用户确认后才执行：

```bash
orca worktree create --project '<project id from project list>' \
  --name 'REQ-005 20261228 门禁框架' \
  --branch feat/req-005-gate-framework \
  --base-branch origin/main \
  --no-parent \
  --member os-hub --member me-todo \
  --agent claude --prompt '读取 os-hub/docs/backlog.md，处理 REQ-005：<一句话>' --json
```

- 用户选择暂不启动 Agent 时，省略 `--agent` 和 `--prompt`。
- 读取 `result.launch`；仅当 `prompt.outcome` 为 `journaled` 或 `handed-to-terminal` 时报告已送达。
- 将工作区标为 `in-progress`，comment 写 `REQ-005 进行中`。
- 通过 os-hub 分支 + PR 将 backlog 状态改为 `进行中`，补工作区名与分支名；等待用户合并。

## 3. 收尾

适用：实现 PR 已由用户合入 main，进入观察期。

1. 核对相关 PR 确实已合入 main，且工作区无待处理改动。
2. 将 Orca 工作区标为 `completed`。
3. 默认设置三天观察期，在 comment 写 `已合入，观察至 YYYY-MM-DD`。
4. 通过 os-hub 分支 + PR 将 backlog 状态改为 `已完成`，记录相关 PR；等待用户合并。
5. 不删除工作区。用户明确要求立即清理时，转入清理流程。

观察期针对 main / 部署后的行为；Git 回滚依靠 revert 或修复 PR，不依赖工作区。

## 4. 清理

适用：观察期结束，或用户明确要求立即清理。

删除前必须用 `orca worktree show` / `orca worktree ps` 和 Git 核对，并在真正删除前立即重查一次：

- 精确 selector 与 REQ、路径、分支相符；
- 相关 PR 已合入；
- 枚举工作区的每个成员仓，逐仓检查未提交、未跟踪和未推送的工作；
- 用精确 selector 列出 Agent 与终端；只要仍有运行、等待、阻塞或空闲会话，就默认阻止删除；如需停止，必须在确认摘要中逐项列出并取得用户授权；
- 观察截止日已到，或用户明确要求跳过。

向用户展示检查结果和将要删除的精确工作区，得到明确确认后才执行：

```bash
orca worktree rm --worktree '<exact selector returned by Orca>' --json
```

如果 Orca 因未提交改动等原因拒绝，停止并报告；绝不自行添加 `--force`。
