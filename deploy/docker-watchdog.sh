#!/usr/bin/env bash
# docker-watchdog.sh — mac-mini Docker 看门狗（部署副本；真源：os-hub/deploy/docker-watchdog.sh）
# 安装：cp 本文件到 ~/data/bin/docker-watchdog.sh + load ~/Library/LaunchAgents/com.jzj.docker-watchdog.plist
# 每 60s 两查：
#   ① daemon 活性：docker info 失败 → open -a Docker（daemon 崩溃自愈，2026-12 已崩 4 次）
#   ② jzj-src-feeds 健康度：连续 2 次 unhealthy → docker restart（挂起类自愈：
#      app 冻死但容器 Up，recommend 接口全挂的事故族，见 ops.md §8）
# 日志：~/data/ops/docker-watchdog.log（自动截断到 5000 行）
set -u
LOG_DIR="$HOME/data/ops"
LOG="$LOG_DIR/docker-watchdog.log"
CNT="$LOG_DIR/.feeds-unhealthy-count"
mkdir -p "$LOG_DIR"
ts() { date '+%Y-%m-%d %H:%M:%S'; }

# ① daemon 活性
if ! docker info >/dev/null 2>&1; then
  echo "$(ts) daemon-down -> open -a Docker" >> "$LOG"
  open -a Docker
  exit 0
fi

# ② src-feeds 挂起自愈（连续 2 次 unhealthy 才动手，避开正常启动期）
ST=$(docker inspect jzj-src-feeds --format '{{.State.Health.Status}}' 2>/dev/null || echo unknown)
if [ "$ST" = "unhealthy" ]; then
  N=$(( $(cat "$CNT" 2>/dev/null || echo 0) + 1 ))
  echo "$N" > "$CNT"
  if [ "$N" -ge 2 ]; then
    echo "$(ts) src-feeds unhealthy x$N -> restart" >> "$LOG"
    docker restart jzj-src-feeds >/dev/null 2>&1
    echo 0 > "$CNT"
  fi
else
  if [ -f "$CNT" ] && [ "$(cat "$CNT")" != "0" ]; then
    echo "$(ts) src-feeds $ST（计数清零）" >> "$LOG"
  fi
  echo 0 > "$CNT"
fi

# 日志防膨胀
[ "$(wc -l < "$LOG" 2>/dev/null || echo 0)" -gt 5000 ] && tail -2000 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
exit 0
