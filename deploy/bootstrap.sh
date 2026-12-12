#!/usr/bin/env bash
# Personal OS 一键部署：拉齐代码 → 构建 → 起服务。
# 用法（mac-mini 上，Git 已配好 SSH 或 https）：
#   cd ~/Projects/jzj-os/os-hub/deploy
#   cp .env.example .env && 填好数据库连接串等
#   ./bootstrap.sh
set -euo pipefail

DEPLOY_DIR="$(cd "$(dirname "$0")" && pwd)"
WORKSPACE_DIR="$(dirname "$(dirname "$DEPLOY_DIR")")"   # ~/Projects/jzj-os
cd "$DEPLOY_DIR"

REPOS=(os-hub agent-crew me-goals me-todo me-life me-mind src-feeds src-gigs src-bills src-we-mp-rss)

echo "== 1/3 拉取代码 =="
for repo in "${REPOS[@]}"; do
  dir="$WORKSPACE_DIR/$repo"
  if [ -d "$dir/.git" ]; then
    echo "-- $repo: git pull"
    git -C "$dir" pull --ff-only
  else
    echo "-- $repo: git clone"
    git -C "$WORKSPACE_DIR" clone "git@github.com:jzj-os/$repo.git"
  fi
done

if [ ! -f .env ]; then
  echo "!! 缺少 .env：cp .env.example .env 并填写数据库连接串后重跑" >&2
  exit 1
fi

echo "== 2/3 构建镜像 =="
docker compose build

echo "== 3/3 启动服务 =="
docker compose up -d
docker compose ps
echo "完成。服务清单与健康状态见上方 ps 输出；龙虾接入配置见 docs/deploy-mac-mini.md。"
