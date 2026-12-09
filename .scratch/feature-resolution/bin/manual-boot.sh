#!/usr/bin/env bash
# 手工启动抓 stdout（refine 第 1 轮失败诊断）
set -u
RUN="D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census"
DOMDIR="$RUN/install/domains"
GF="$RUN/install/payara7/glassfish/bin/asadmin"
{ jps -m 2>/dev/null | grep -F domains/bench | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null
done
rm -rf "$DOMDIR/bench/osgi-cache"
sh "$GF" --interactive=false start-domain --domaindir "$DOMDIR" bench > D:/AIspace/Payara/.scratch/feature-resolution/work/r1-stdout.log 2>&1
echo "--- stdout 尾部 ---"
tail -15 D:/AIspace/Payara/.scratch/feature-resolution/work/r1-stdout.log
echo "--- server.log 大小 ---"
ls -la "$DOMDIR/bench/logs/server.log" | awk '{print $5}'
