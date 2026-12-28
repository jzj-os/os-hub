---
name: req
description: jzj-os 需求立项与 Orca 工作区执行器。当用户说「加个需求」「记到 backlog」「记一条需求」「立项」「建需求工作区」「开个 REQ 工作区」「这条需求做完了/收尾」时使用：在 os-hub docs/backlog.md 维护 REQ 条目，按约定命名建 Orca 工作区，更新状态，合入后清理。
---

# jzj-os 需求立项（req）

把 jzj-os 的工程需求从「聊出来」推进到「有工作区、有分支、有状态」。
**真源是 `os-hub/docs/backlog.md`**：编号、状态、命名约定都以它为准，不自由发挥。
Orca 命令细节见 `orca-cli` 技能。

## 0. 前置核对（不过就停手）

1. 读 `os-hub/docs/backlog.md`（main 最新版；先 `git fetch origin`）
2. 现有条目编号取最大 REQ 编号 + 1，补零三位（如 REQ-005）
3. 所有写操作一律分支 + PR，**不直推 main，不 merge**（合并由用户本人执行）

## 1. 入池（新需求，状态 待立项）

照文件末尾模板追加条目，字段一个不少：

```markdown
## REQ-00X · 标题

- **日期**：YYYY-MM-DD
- **状态**：待立项
- **工作区 / 分支**：
- **需求一句话**：
### 动机
### 边界与待定
```

改完在 os-hub 建分支（`docs/req-00X-backlog` 或沿用 `docs/backlog-*`）→ 提交 → push → 开 PR → 停手。

## 2. 立项（建工作区，状态 进行中）

### 命名（必须统一）

| 项 | 格式 | 示例 |
|---|---|---|
| 工作区名 | `REQ-<编号> <YYYYMMDD> <简述>` | `REQ-005 20261228 门禁框架` |
| 分支名 | `<type>/req-<编号>-<简述>` | `feat/req-005-gate-framework` |

- 日期为立项日，只放工作区名；分支名不放日期
- `<type>` 取 `feat` / `fix` / `chore` / `docs`，全小写 ASCII
- 显式传 `--branch`，不让 Orca 从中文工作区名派生

### 基线（坑）

Orca 默认基线跟随主 checkout 的当前分支，不一定是 main。
先 `git -C ~/Projects/jzj-os/<仓> fetch origin`，建工作区时显式传
`--base-branch origin/main`；**不基于其他需求分支**。

### 建工作区

jzj-os 成员仓不是独立 repo：**必须用 `--project` + `--member`**，
`--repo name:<仓>` 会报 `repo_not_found`。多仓需求只带相关成员，单仓需求带一个。

```bash
# 多仓需求
orca worktree create --project repo:f5321af9-a488-4e8d-a8ea-b62fe3a1b540 \
  --name 'REQ-005 20261228 门禁框架' \
  --branch feat/req-005-gate-framework \
  --base-branch origin/main \
  --member os-hub --member me-todo \
  --agent claude --prompt '做 os-hub/docs/backlog.md 的 REQ-005：<一句话>' --json

# 单仓需求
orca worktree create --project repo:f5321af9-a488-4e8d-a8ea-b62fe3a1b540 \
  --name 'REQ-005 20261228 门禁框架' \
  --branch feat/req-005-gate-framework \
  --base-branch origin/main \
  --member me-todo \
  --agent claude --prompt '做 os-hub/docs/backlog.md 的 REQ-005：<一句话>' --json
```

- 读 `result.launch`：`prompt.outcome` 为 `journaled` / `handed-to-terminal` 才算送达
- 工作区卡片标状态并写 comment：

```bash
orca worktree set --worktree '<新工作区 selector>' \
  --workspace-status in-progress --comment 'REQ-005 进行中' --json
```

- 更新 backlog 条目：状态 `进行中`，补上工作区名与分支名（同样走分支 + PR）

## 3. 收尾（已完成）

1. 确认 PR 已合入 main（由用户合并；AI 不调用 merge）
2. backlog 条目状态改 `已完成`（走分支 + PR）
3. 删工作区：`orca worktree rm --worktree '<selector>' --json`
   - 有未提交改动会拒绝；不要擅自 `--force`
   - 观察期看 main，不依赖 worktree；合入后即可删

## 硬规矩

- 一个 REQ 一个工作区；需求不混分支
- 一律 PR、用户本人合并、发布只从 main（见 os-hub `CLAUDE.md`）
- 编号、状态、合入情况都读真源确认，不凭记忆猜
