#!/usr/bin/env bash
# 预清理: wmic 精准杀 bench 残留 JVM + 清 cache（跑测量前的准备）
set -u
RUN="D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census"
DOMDIR="$RUN/install/domains"
echo "== 杀 bench 残留 JVM =="
for pid in $(wmic process where "name='java.exe'" get processid,commandline 2>/dev/null | grep -a "bench" | grep -ao '[0-9]* *$' | tr -d ' '); do
  echo "  taskkill $pid"
  taskkill //F //PID "$pid" 2>/dev/null
  sleep 1
done
echo "== 清 cache =="
rm -rf "$DOMDIR/bench/osgi-cache"
echo "== 确认 =="
wmic process where "name='java.exe'" get processid,commandline 2>/dev/null | grep -ac "bench" || true
