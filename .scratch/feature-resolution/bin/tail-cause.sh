#!/usr/bin/env bash
# 提取最新轮转日志的末端缺口（最后一个 osgi.wiring.package requirement）
set -u
LOGS="D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install/domains/bench/logs"
LATEST=$(ls -t "$LOGS" | grep -a "^server.log_" | head -1)
grep -ao "osgi.wiring.package; ([^)]*)" "$LOGS/$LATEST" | tail -3
echo "== 引用 bundle 链 =="
grep -ao "Unable to resolve [a-z.]*\[[0-9]*\]" "$LOGS/$LATEST" | tail -5
