#!/usr/bin/env bash
# 看 server.log 的时间字段实际格式
set -u
LOG="/home/zlc/payara-slim-bench/install/payara7/glassfish/domains/bench/logs/server.log"
echo "== 首行原文 =="
head -2 "$LOG" 2>/dev/null | head -c 400
echo
echo "== timeMillis 出现形式样本 =="
grep -ao 'timeMillis[=: ]*[0-9]*' "$LOG" 2>/dev/null | head -3
echo "== 行数 =="
wc -l < "$LOG" 2>/dev/null
