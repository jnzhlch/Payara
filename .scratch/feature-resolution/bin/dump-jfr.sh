#!/usr/bin/env bash
# 活体 JFR dump + 初步分析
set -u
PID=609
JFR="/home/zlc/payara-slim-bench/logs-wsl/boot-dump.jfr"
echo "== jcmd JFR.dump =="
jcmd "$PID" JFR.dump filename="$JFR" 2>&1 | head -2
ls -la "$JFR" 2>/dev/null | awk '{print "jfr 大小:", $5}'
echo "== jfr summary（事件类型 TOP）=="
jfr summary "$JFR" 2>&1 | head -24
