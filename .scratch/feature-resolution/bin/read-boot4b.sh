#!/usr/bin/env bash
# 读本轮 server.log 的特性解析与 SEVERE
set -u
L="/home/zlc/payara-slim-bench/install/payara7/glassfish/domains/bench/logs/server.log"
echo "== 特性解析 =="
grep -a "bundle" "$L" | tail -1 | head -c 300
echo
echo "== SEVERE 详情 =="
grep -aA3 "NCLS-CORE-00043\|SEVERE" "$L" | grep -av "_ThreadID\|^\s*at \|^\[\[#|" | tail -8 | head -c 700
echo
echo "== 尾部 =="
tail -3 "$L" | head -c 300
echo
