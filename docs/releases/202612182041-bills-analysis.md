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

- [ ] V1–V7 逐项结果
- [ ] 执行时间戳 / agent-crew HEAD / os-hub HEAD：
