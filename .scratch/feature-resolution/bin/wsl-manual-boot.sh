#!/usr/bin/env bash
# WSL 手工前台启动（抓完整输出）
set -u
DST="/home/zlc/payara-slim-bench/install"
GF="$DST/payara7/glassfish/bin/asadmin"
DOMDIR="$DST/domains"
echo "== asadmin 版本探测 =="
sh "$GF" version 2>&1 | head -3
echo "== 前台 start-domain（60s 超时杀）=="
sh "$GF" --interactive=false start-domain --domaindir "$DOMDIR" bench 2>&1 | head -c 1500 &
BP=$!
sleep 60
kill $BP 2>/dev/null
echo
echo "== java 进程 =="
jps -m 2>/dev/null | grep -av Jps | head -3
echo "== 4848 =="
curl -s -o /dev/null -w "%{http_code}" --max-time 3 "http://127.0.0.1:4848" 2>/dev/null || echo "（不通）"
echo
