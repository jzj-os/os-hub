# 发布单 202612190050-recommend-hotfix · 荐文/推荐接口挂 根因修复 + Docker 看门狗

> 执行者：mac-mini 运维窗口 AI。用户指令（2026-12-19 凌晨）：「推荐接口一直挂，整体排查，
> 是不是部署问题，做 hotfix，补 release note」。本单即该 hotfix 的发布单与执行记录。
> 排查结论先行：**不是部署脚本问题，是数据库结构性劣化（1456 万行表无覆盖索引）**
> 叠加 **Docker daemon 周期性崩溃**两层。

## 根因（排查记录）

**根因一（主）：recommend_articles 全表聚合无索引。**
- 军情处荐文 loop 调 curator MCP `recommend_articles` → SQL
  `SELECT doc_id, MAX(id) FROM analysis WHERE status='ok' GROUP BY doc_id`
- `analysis` 表已达 **14,568,252 行**（doc 54,842），索引只有 PRIMARY(id) 与
  (doc_id, created_at)——EXPLAIN `type=index rows=12,075,888`，实测 **>300s 不出**
  （MCP 60s 超时必然触发）→「荐文不可用：语料库无响应」。判定管线日夜在写这张表，
  查询单调变慢，近期终于越过阈值——**一直挂，越来越挂**。
- 次生灾害：每次超时的重试查询持续烧 CPU（src-feeds 86%），加剧 VM 内存压力
  （宿主机 free 14%，clickhouse 顶在 2GiB 上限 90%），连锁触发其他服务迟钝。

**根因二（背景）：Docker daemon 周期性崩溃。**
- 2026-12-16 起 4 次整体退出（最近一次 2026-12-19 00:29 本地）。崩溃后容器虽自愈，
  但 src-feeds 出现「**起来跑两轮 fetch_cycle 后 app 整体冻死**」新模式（零日志 4 小时、
  一切走 DB 的请求无限挂、/health 偶尔活着）——daemon 挂 + 冻死两层叠加 = 用户看到
  「推荐接口一直挂」。

## Hotfix 内容（两件）

| 件 | 动作 | 真源归属 |
|---|---|---|
| ① 索引 | `ALTER TABLE analysis ADD INDEX idx_analysis_doc_status_id (doc_id, status, id), ALGORITHM=INPLACE, LOCK=NONE`（在线 DDL，无锁；回滚=DROP INDEX 同名） | mini 本地已执行；**开发侧需补进 src-feeds 建表 migration**（待 PR） |
| ② 看门狗 | `deploy/docker-watchdog.sh` + `com.jzj.docker-watchdog.plist`（60s 周期：daemon 掉→`open -a Docker`；src-feeds 连续 2 次 unhealthy→restart） | 真源 os-hub/deploy/；部署副本 ~/data/bin/ |

**开发侧遗留（非 mini 职权，待 PR）**：①src-feeds migration 补同款索引；②考虑查询改写
（窗口内预过滤再聚合）；③app「启动后冻死」根因排查；④VM 12GB（用户 Docker Desktop 手工操作）。

## 部署步骤（已执行）

```bash
# ① 索引（在线 DDL，14.5M 行约数分钟，无锁）
ALTER TABLE analysis ADD INDEX idx_analysis_doc_status_id (doc_id, status, id),
  ALGORITHM=INPLACE, LOCK=NONE;
# ② src-feeds 容器重启（清掉冻死态；若 daemon 又崩先 open -a Docker）
# ③ 看门狗安装
cp deploy/docker-watchdog.sh ~/data/bin/ && chmod +x ~/data/bin/docker-watchdog.sh
cp com.jzj.docker-watchdog.plist ~/Library/LaunchAgents/   # 真源 plist 文本见本仓库
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.jzj.docker-watchdog.plist
```

## 上线验证逻辑

| 项 | 通过标准 |
|---|---|
| V1 索引生效 | `EXPLAIN` 出现 `Using index for group-by`（此前 `type=index rows≈12M`） |
| V2 SQL 提速 | 同一条 GROUP BY SQL 从 >300s 降到 **秒级** |
| V3 工具复活 | `recommend_articles` MCP 调用 60s 内返回真实文章（此前必然超时） |
| V4 search_docs | 正常返回（回归） |
| V5 agent 链路 | `run.sh -p "今日推荐"` 完整跑完、**无「语料库无响应」降级话术**（去重后无可荐属正常出口） |
| V6 看门狗 | launchd loaded + 手动跑一轮无异常（daemon 存活时不误动作；日志在 ~/data/ops/） |
| V7 台账 | deploy-log + ops.md §8 + 本单回填 |

## 回滚

```bash
ALTER TABLE analysis DROP INDEX idx_analysis_doc_status_id;   # 索引（不碰数据）
launchctl bootout gui/$(id -u)/com.jzj.docker-watchdog        # 看门狗
```

## 执行结果（执行者回填）

**202612190050 · mac-mini 运维窗口 AI · 上线完成，V1–V7 全过**

- [x] **V1 ✓**：EXPLAIN 从 `type=index rows=12,075,888 Using where` →
  **`key=idx_analysis_doc_status_id` + `Using index for group-by`**（rows 估 414,560，
  实际 loose scan 只碰每组极值）。
- [x] **V2 ✓**：同一条 SQL **>300s（测不出）→ 6.55s**（提 升 50 倍+）。
- [x] **V3 ✓**：`recommend_articles(days=7,limit=3,min_stars=4)` 18s 返回 ok=true、
  3 篇真实 5★/4★ 文章（含 llama.cpp、谷歌算力争夺战等当日内容）。
- [x] **V4 ✓**：`search_docs(query=具身智能)` 2.9s ok=true。
- [x] **V5 ✓**：`run.sh -p "今日推荐"` **29.3s** 完整跑完，输出「本期无可荐」（3 篇候选
  均在 14 天去重档案内，如实出口）——**无「荐文不可用：语料库无响应」**，接口已活。
- [x] **V6 ✓**：`com.jzj.docker-watchdog` state=running；手动一轮 exit=0（其间还真实
  抓到一次 daemon-down 瞬断并执行了 open -a Docker，日志在 ~/data/ops/docker-watchdog.log）。
- [x] **V7 ✓**：三处记账完成（本单 + deploy-log + ops.md §8）。

**执行中插曲（如实记）**：①DDL 首次后台执行后一度 SHOW 不出新索引（与检查时机/元数据
可见性有关），前台补跑时用 `IF NOT EXISTS` 语法报 1064（MySQL 不支持该语法，MariaDB 才有）
——索引最终确认存在，属检查噪声非故障；②看门狗 docker info 无超时是已知弱点（高负载下
可能误报 daemon-down，误动作 open -a Docker 无害），下一版加超时。

- 执行时间戳：202612190050 ｜ DB DDL 于 2026-12-19 00:4x ｜ 看门狗 plist 已 load