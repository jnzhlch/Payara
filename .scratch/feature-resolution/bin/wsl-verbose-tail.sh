#!/usr/bin/env bash
# verbose 启动，只抓输出尾部（启动失败的原因段）
set -u
RUN="/home/zlc/payara-slim-bench/install"
GF="$RUN/payara7/glassfish/bin/asadmin"
{ jps -m 2>/dev/null | grep -F "bench" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null
done
rm -rf "$RUN/payara7/glassfish/domains/bench/osgi-cache"
mkdir -p /home/zlc/payara-slim-bench/logs-wsl
timeout 240 sh "$GF" --interactive=false start-domain --verbose bench > /home/zlc/payara-slim-bench/logs-wsl/vb-full.log 2>&1
echo "== 输出尾部（错误段）=="
tail -c 1500 /home/zlc/payara-slim-bench/logs-wsl/vb-full.log | grep -av "^\s*at \|^\s*\.\.\." | tail -12
echo "== 进程 =="
{ jps -m 2>/dev/null | grep -F "bench" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null
done
