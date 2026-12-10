#!/usr/bin/env bash
# 读训练轮的失败原因（start-domain failed 之前）
set -u
L="/home/zlc/payara-slim-bench/logs-wsl/cds-final-train.log"
echo "== 大小: $(ls -la "$L" 2>/dev/null | awk '{print $5}') =="
echo "== 错误相关行 =="
grep -a "Error\|error\|SEVERE\|严重\|Exception\|CDS\|Archive" "$L" 2>/dev/null | head -8 | head -c 800
echo
echo "== 尾部 10 行 =="
tail -10 "$L" 2>/dev/null | grep -av "^\s*at \|^\s*$" | tail -6 | head -c 500
echo
