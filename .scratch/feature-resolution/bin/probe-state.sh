#!/usr/bin/env bash
# 域状态诊断: 进程/端口/最新日志尾部
set -u
RUN="D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census"
LOGS="$RUN/install/domains/bench/logs"
echo "== java 进程（bench）=="
jps -m 2>/dev/null | grep -F domains/bench || echo "（无 bench 进程）"
echo "== 端口监听 =="
netstat -ano 2>/dev/null | grep -aE "4848|8080" | grep -ai listen | head -4 || echo "（4848/8080 均无监听）"
echo "== logs 目录最新 3 个 =="
ls -t "$LOGS" | head -3
echo "== 最新轮转日志的缺口/错误 =="
LATEST_ROT=$(ls -t "$LOGS" | grep -a "^server.log_" | head -1)
if [ -n "$LATEST_ROT" ]; then
  grep -a "Unable to resolve" "$LOGS/$LATEST_ROT" | tail -1 | head -c 400
  echo
  grep -ac "SEVERE\|严重" "$LOGS/$LATEST_ROT"
else
  echo "（无轮转文件）"
fi
