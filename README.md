# harbor

我的 Personal OS 的港湾：所有子系统在这里停靠、统一管理，也是我学习 agent 设计与架构的练手场。

harbor 本身不承载业务逻辑。它负责三件事：

1. **workspace**：在本地统一管理 8 个子系统仓库（状态、起停、端口、文档），原仓库原地不动
2. **架构真源**：Personal OS 的整体架构、分层规则、隐私边界、跨系统契约都以这里为准
3. **agent 层**：龙虾之下的事业助理、生活助理（基于 pi），以及记忆与评测设施

## 上手

```bash
bin/link-repos    # 在 repos/ 下为 8 个子系统建软链接（原仓库在 harbor 的上级目录）
```

## 文档

- [运维规范](docs/ops.md)：端口服务总表、Git 规矩、环境变量、故障档案——任何服务操作先查这里
- [架构说明](docs/architecture.md)：定位、整体架构、系统清单、分层规则、记忆与评测、隐私、手机 app、workspace
- [路线图](docs/roadmap.md)：分阶段计划与待定问题

## 子系统

| 领域 | 系统 | 一句话 |
|---|---|---|
| 目标 | [compass](https://github.com/zjjiang/compass) | OKR 管理，版本快照 |
| 事业&金钱 | [deputy](https://github.com/zjjiang/deputy) | 事业副业二把手，门禁审批 |
| | [order-scout](https://github.com/zjjiang/order-scout) | 商机发现与接单决策 |
| | [feed-curator](https://github.com/zjjiang/feed-curator) | 资讯采集、AI 评分、检索 |
| | [we-mp-rss](https://github.com/zjjiang/we-mp-rss) | 微信公众号转 RSS（上游 fork） |
| 生活&健康 | [steward](https://github.com/zjjiang/steward) | 生活管家：运动、饮食、身体、通勤 |
| | [credi-insights](https://github.com/zjjiang/credi-insights) | 信用卡账单解析与消费分析 |
| | [anchor](https://github.com/zjjiang/anchor) | 情绪管理，最私密的子系统 |
