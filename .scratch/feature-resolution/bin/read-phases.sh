#!/usr/bin/env bash
# 直接读 server.log 关键行（绕过过滤链）
set -u
LOG="/home/zlc/payara-slim-bench/install/payara7/glassfish/domains/bench/logs/server.log"
echo "== 总行数: $(wc -l < "$LOG") =="
echo "== Grizzly/监听行（含 timeMillis 前段）=="
grep -a "bound to" "$LOG" | head -3
echo "== 服务 TOP（startup time 行原文）=="
grep -a "startup time :" "$LOG" | head -12
echo "== 总计行 =="
grep -a "startup services(" "$LOG" | head -2
