#!/usr/bin/env bash
# 读本轮 boot 日志全文
set -u
echo "== /tmp/wsl-boot.log =="
cat /tmp/wsl-boot.log 2>/dev/null | tail -c 1200
echo
echo "== server.log（域日志）尾部 =="
L="/home/zlc/payara-slim-bench/install/payara7/glassfish/domains/bench/logs/server.log"
ls -la "$L" 2>/dev/null | awk '{print $5}'
tail -c 2000 "$L" 2>/dev/null | grep -av "^\s*at \|^\s*$\|^\.\.\." | tail -8 | head -c 700
echo
