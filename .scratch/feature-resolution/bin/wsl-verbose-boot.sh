#!/usr/bin/env bash
# 前台 verbose 启动 40s 抓完整输出（不再后台化）
set -u
RUN="/home/zlc/payara-slim-bench/install"
GF="$RUN/payara7/glassfish/bin/asadmin"
{ jps -m 2>/dev/null | grep -F "bench" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null
done
rm -rf "$RUN/payara7/glassfish/domains/bench/osgi-cache"
echo "== 前台 verbose 启动（40s 截断）=="
timeout 40 sh "$GF" --interactive=false start-domain --verbose bench 2>&1 | head -c 2000
echo
echo "== 截断 =="
{ jps -m 2>/dev/null | grep -F "bench" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null
done
