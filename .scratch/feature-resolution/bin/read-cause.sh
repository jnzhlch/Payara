#!/usr/bin/env bash
# 读最新轮转日志的 resolver 完整诊断链
set -u
LOGS="D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install/domains/bench/logs"
LATEST=$(ls -t "$LOGS" | grep -a "^server.log_" | head -1)
[ -n "$LATEST" ] || { echo "无轮转日志"; exit 0; }
echo "== $LATEST =="
grep -a "Unable to resolve" "$LOGS/$LATEST" | tail -2
grep -a "caused by" "$LOGS/$LATEST" | head -4
