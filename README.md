# os-hub

Personal OS 的管理仓库：GitHub 组织 [jzj-os](https://github.com/jzj-os)，本地统一放在 `~/Projects/jzj-os/`。这里是架构真源、运维规范和运维工具的所在，不承载业务逻辑。

## 上手

```bash
cd ~/Projects/jzj-os/os-hub
bin/os status    # 所有子仓库的 git 状态
bin/os list      # 服务与基础设施清单及运行状态
bin/os doctor    # 环境体检
bin/os up/down   # 按需起停（清单见 repos.yaml）
```

## 文档

- [使用手册](docs/usage.md)：口令表（晨报/点兵/复盘/上课……）、龙虾 cron 模板——日常怎么用看这里
- [运维规范](docs/ops.md)：端口服务总表、Git 规矩、环境变量、故障档案——任何服务操作先查这里
- [架构说明](docs/architecture.md)：定位、整体架构、系统清单、分层规则、Agent 设计、隐私边界
- [路线图](docs/roadmap.md)：分阶段计划与待定问题

## 仓库一览（层-职能命名）

| 层 | 仓库 | 一句话 |
|---|---|---|
| os- 管理层 | 本仓库 | 清单、运维工具、架构与运维文档 |
| agent- | [agent-crew](https://github.com/jzj-os/agent-crew) | 两个 pi 助理、龙虾配置、端到端测试 |
| me- 个人数据 | [me-goals](https://github.com/jzj-os/me-goals) | 目标（原 compass） |
| | [me-todo](https://github.com/jzj-os/me-todo) | 待办：项目、主攻、情报问答（原 deputy） |
| | [me-life](https://github.com/jzj-os/me-life) | 生活：运动、饮食、身体、通勤（原 steward） |
| | [me-mind](https://github.com/jzj-os/me-mind) | 心理：打卡、压力、模式（原 anchor） |
| src- 外部数据 | [src-feeds](https://github.com/jzj-os/src-feeds) | 资讯采集、AI 评分、检索（原 feed-curator） |
| | [src-gigs](https://github.com/jzj-os/src-gigs) | 商机发现与接单决策（原 order-scout） |
| | [src-bills](https://github.com/jzj-os/src-bills) | 信用卡账单解析（原 credi-insights） |
| | [src-we-mp-rss](https://github.com/jzj-os/src-we-mp-rss) | 微信公众号转 RSS（上游 fork） |

> 注：只改了仓库名，代码里的包名、MCP 名、环境变量、数据库文件名暂未改（me-life 里的程序仍叫 steward）。
