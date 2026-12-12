#!/bin/bash
# 知识库 -> GitHub 每日同步脚本
# 由 launchd 调用，也可手动执行：bash scripts/sync.sh
set -uo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
LOG="$REPO/sync.log"
BRANCH="main"

cd "$REPO" || exit 1

ts() { date '+%Y-%m-%d %H:%M:%S'; }
log() { echo "[$(ts)] $*" >> "$LOG"; }

log "===== 同步开始 ====="

# 清理 30 天前的日志，避免无限增长
if [ -f "$LOG" ] && [ "$(wc -l < "$LOG")" -gt 2000 ]; then
    tail -500 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
fi

git add -A

if git diff --cached --quiet; then
    log "无变更，跳过提交"
    exit 0
fi

CHANGED=$(git diff --cached --name-status | awk '{print $2}' | head -50)
COUNT=$(git diff --cached --name-only | wc -l | tr -d ' ')

git commit -q -m "sync: $(date '+%Y-%m-%d %H:%M') 更新 ${COUNT} 个文件"

if git push -q origin "$BRANCH" 2>>"$LOG"; then
    log "推送成功，${COUNT} 个文件："
    echo "$CHANGED" | while read -r f; do log "  - $f"; done
else
    log "!!! 推送失败，请检查网络或 SSH 密钥"
    exit 1
fi

log "===== 同步结束 ====="
