#!/usr/bin/env bash
# server.log 的最后 30 行原文（含解析回显/错误）
set -u
L="/home/zlc/payara-slim-bench/install/payara7/glassfish/domains/bench/logs/server.log"
grep -a "FeatureResolver\|解析: " "$L" | tail -2 | head -c 400
echo
echo "===最后 20 行==="
tail -20 "$L" | grep -av "^\s*at \|^\s*\.\.\." | tail -10 | head -c 800
echo
