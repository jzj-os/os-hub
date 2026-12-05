# harbor · Personal OS 元仓库

harbor 是 Personal OS 的管理层：统一管理 8 个子系统仓库（软链接见 `repos/`，不进 git）、架构真源与运维规范。业务逻辑都在子仓库里，harbor 不写业务代码。

## 文档地图（动手前先读相关章节）

- `docs/architecture.md`：整体架构（龙虾入口 + 事业/生活两个 pi 助理 + 能力层）、分层规则、隐私边界
- `docs/ops.md`：**运维规范**——端口服务总表、Git 规矩（deputy/feed-curator 禁止直接 push main）、环境变量登记、故障档案。任何服务操作 / 排障先查这里
- `docs/roadmap.md`：P0-P5 路线图与待定问题

## 在这个仓库工作的规矩

- 8 个子系统仓库原地不动，harbor 通过 `repos/` 软链接引用（`bin/link-repos` 重建）
- 子仓库的改动一律在子仓库自己的仓库里提交，遵循它自己的 CLAUDE.md 规矩
- harbor 自身可直接推 main，约定式 commit message
- 端口、部署方式、环境变量有变化时，同步更新 `docs/ops.md`（各 AI 都以它为准）
