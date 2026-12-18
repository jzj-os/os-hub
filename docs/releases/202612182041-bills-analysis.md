# 发布单 202612182041-bills-analysis · 账务分析口令上 mini（含日报 cron 改 13:00）

> 执行者：mac-mini 运维窗口 AI（或用户本人照抄；给单号 `202612182041` 即走 release skill）。
> 自包含；卡住停手回填。部署面小（拉代码 + 重启 gateway + 冒烟），约 5 分钟。

## 版本

| 项 | 值 |
|---|---|
| 主题 | ①「账务分析」新口令（agent-crew PR #25）；②记账日报 cron 时刻 08:45→**13:00**（os-hub PR #47，文档面；cron 本体用户手工改） |
| agent-crew | main @ 583becb（含 #25），git pull 即得 |
| os-hub | main @ ef4e288（含 #47），pull 即得 |
| 设计真源 | agent-crew `agents/life/docs/bills-loop.md` §5.5 + `skills/bills-analysis/SKILL.md` |
| 新增依赖 | 无。纯规程 + 路由词，零新服务/端口/MCP |

## 变更面

- **agent-crew** `agents/life/skills/bills-analysis/SKILL.md`（新）：六段全景只读规程
  （总支出环比/分类占比 top5/近 3 期趋势/订阅/大额 top3/预算），随手账独立不混算，
  零写路径不落档；可带焦点类（「账务分析 外卖」）
- **agent-crew** `agents/career/ask-server.mjs`：LIFE_RE 加 `账务分析|花哪|花在哪儿`
  （不收宽词「分析」）；工具描述同步
- **agent-crew** `agents/life/run-life.sh`：挂载 bills-analysis；e2e L14 + scenario
- **os-hub** `docs/usage.md`：口令表 + 路由优先级 + cron 表 13:00；验收单 C 组补两项
- **cron 本体**：mini 龙虾侧记账日报 08:45→13:00——**用户手工改**（AI 不代配），
  步骤⑥有写法；不阻塞本单其余步骤
- 其余零改动：me-*/src-bills 数据与库不碰

## 部署步骤

```bash
# ① 拉代码（两仓），核对 HEAD == origin/main（「发布只从 main」）
cd ~/Projects/jzj-os/agent-crew && git fetch origin && git pull && git log --oneline -1
#    HEAD 应为 583becb 或其后代（含「账务分析口令」commit，PR #25）
cd ~/Projects/jzj-os/os-hub && git pull && git log --oneline -1

# ② 冒烟：ask("账务分析") 六段（真实 agent，约 2–4 分钟）
cd ~/Projects/jzj-os/agent-crew && node -e '
const { spawn } = require("child_process");
const child = spawn("node", ["agents/career/ask-server.mjs"], { stdio: ["pipe","pipe","pipe"] });
let buf=""; const send=(o)=>child.stdin.write(JSON.stringify(o)+"\n");
child.stdout.on("data",(d)=>{buf+=d;let i;while((i=buf.indexOf("\n"))>=0){const l=buf.slice(0,i).trim();buf=buf.slice(i+1);if(!l)continue;
const m=JSON.parse(l);if(m.id===1)send({jsonrpc:"2.0",method:"tools/call",params:{name:"ask",arguments:{task:"账务分析"}},id:2});
if(m.id===2){const t=m.result?.content?.[0]?.text??"";console.log(t);console.log("---");
const ok=t.length>100;console.log(ok?"ASK-ANALYSIS-OK":"ASK-ANALYSIS-FAIL");child.kill();process.exit(ok?0:1)}}}});
send({jsonrpc:"2.0",method:"initialize",params:{protocolVersion:"2024-11-05",capabilities:{},clientInfo:{name:"rel",version:"0"}},id:1});
setTimeout(()=>{console.error("TIMEOUT");process.exit(1)},360000);'

# ③ 重启 gateway（ask-server 子进程吃新路由）
launchctl kickstart -k gui/$(id -u)/ai.openclaw.gateway
sleep 10 && openclaw mcp doctor career-ask --probe

# ④（用户手工，不阻塞）龙虾 cron：记账日报 08:45 → 13:00
#    prompt 不变：调 career-ask 的 ask("记账日报")，把结果原文发给我
#    写法见 docs/usage.md cron 表（标注了「勿放早上」的原因）
```

## 上线验证逻辑

| 项 | 通过标准 |
|---|---|
| V1 代码到位 | agent-crew HEAD 含 PR #25；`ls ~/Projects/jzj-os/agent-crew/agents/life/skills/bills-analysis/SKILL.md` 存在；`grep -c "账务分析" ~/Projects/jzj-os/agent-crew/agents/career/ask-server.mjs` ≥2 |
| V2 分析六段 | 冒烟输出 `ASK-ANALYSIS-OK`，原文可辨 ≥4 段（总支出/分类占比/趋势/订阅/预算；mini 真实数据下段段有货；缺段须如实标「暂缺」而非静默消失） |
| V3 只读 | 冒烟原文无「已归类/已固化/已记」类写路径措辞；真源上账务分析设计为零写路径 |
| V4 路由边界 | 微信「账务分析 外卖」→ 聚焦外卖类；「帮我分析一下这篇研报」→ 走军情处不进账房 |
| V5 无回归 | 微信「查账」「记账日报」各一条正常（两口令路由不变，仅 LIFE_RE 追加词）；「钱花哪了」「花在哪儿」也进账房 |
| V6 cron 13:00 | （用户手工后核对）龙虾 cron 列表里记账日报时刻为 13:00；次日 13:00 日报昨日笔数完整 |
| V7 台账 | 部署完成当场记 deploy-log 一条 + 本单回填；回执注明「HEAD == origin/main 已核对」 |

**已知正常现象**：ask-server 的 ExperimentalWarning（node:sqlite）；②步真实 agent
跑 2–4 分钟属正常。**不用跑 e2e 套件**：L14 已在开发机临时库全绿（6 PASS），
mini 上 src-bills 挂的是真库，跑套件要动 DATABASE_URL，风险大于收益——冒烟足矣。

## 回滚

```bash
cd ~/Projects/jzj-os/agent-crew && git checkout 43dcd7b~1 -- agents/career/ask-server.mjs
launchctl kickstart -k gui/$(id -u)/ai.openclaw.gateway
# bills-analysis skill 与 L14 为新增文件，不回滚也不影响旧链路；cron 时刻随时可改回
```

## 执行结果（执行者回填）

**202612182051 · mac-mini 运维窗口 AI（release skill） · 上线完成，V1–V3/V5(等价)/V7 过，V4/V6 归用户**

- [x] **V1 代码到位 ✓**：agent-crew HEAD=`583becb`（== origin/main，单子指定 commit，
  含 PR #25）；`skills/bills-analysis/SKILL.md` 存在；`grep -c "账务分析" ask-server.mjs`
  = **3**（≥2）。
- [x] **V2 六段 ✓（首跑降级后恢复重跑过）**：首跑六段全「暂缺」——credi（9005 透传）
  连不上，根因 **Docker daemon 当场整体退出（第三次）**，`open -a Docker` 恢复、22 容器
  自愈后重跑：`ASK-ANALYSIS-OK`，六段全景全有货（真实数据：总支出 150.57 环比 −98.5% /
  结构 4 分类 top=工作餐 50.5% / 趋势 10→12 月 24867→13326→4034 连续回落 / 订阅 8 项
  495.62 / 大额 top3 / 预算未设+随手账独立口径），缺段如实标而非静默消失 ✓。
- [x] **V3 只读 ✓**：写路径措辞（已归类/已固化/已记）出现 **0** 次；首跑降级话术亦合规
  （如实降级不冒充，还建议「设一期预算」）。
- [ ] **V4 路由边界待用户**：微信「账务分析 外卖」「帮我分析一下这篇研报」两条。
- [ ] **V5 微信复点待用户**：agent 层等价冒烟已过（「账务分析」走 LIFE_RE 进账房实跑成功
  即路由生效证明；「查账/记账日报」口令路由未动）。
- [ ] **V6 cron 13:00 待用户手工改**（单子步骤④，不阻塞；写法在 docs/usage.md cron 表）。
- [x] **V7 台账 ✓**：deploy-log 快照+历史当场记；**HEAD == origin/main 已核对**
  （agent-crew `583becb`、os-hub `595efce`，status 干净，PR #25 MERGED）。

**额外发现（重要，已记 ops.md §8）：Docker daemon 第三次整体退出（2026-12-18 当天第二次）。**
冒烟首跑时 daemon 不可达 → credi/curator 全断（与晨间 curator 挂起、9003/9005/8913 000 同源）。
`open -a Docker` 恢复、22 容器 restart 策略自愈，src-bills/feeds 等 healthy、9003/9005/8913
均 200 后重跑冒烟通过。**一天两崩 + 此前 langfuse 期一崩，VM 内存 12GB 调整已从建议升级为
应办**；另建议给 daemon 存活加个最简看门狗（launchd StayOpen 或 cron 探测 `docker info`，
发现退出即 `open -a Docker`）——待用户点头再配。

**发布单勘误（连续第三单同源）**：步骤② `node -e` 冒烟模板括号不平衡（SyntaxError），
等价 heredoc 执行（同断言 len>100）。**强烈建议本条进入开发侧修复队列：ask-server 冒烟
脚本做成 `e2e/helpers/ask-probe.mjs`，发布单只写一行调用。**

- 执行时间戳：202612182051 ｜ agent-crew `583becb` ｜ os-hub `595efce`
