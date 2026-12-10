#!/usr/bin/env bash
# 读 CDS 最终实验的中间输出
set -u
L="/home/zlc/payara-slim-bench/logs-wsl/cds-final-train.log"
echo "== 训练日志尾部 =="
tail -8 "$L" 2>/dev/null | grep -av "^\s*at \|^\s*$" | head -c 500
echo
echo "== server.log 的 total =="
grep -a "startup services(" /home/zlc/payara-slim-bench/install/payara7/glassfish/domains/bench/logs/server.log 2>/dev/null | tail -1 | grep -ao "startup services([0-9]*ms), total([0-9]*ms)"
echo "== 归档 =="
ls -la /home/zlc/payara-slim-bench/web-slim.jsa 2>/dev/null | awk '{print $5}' || echo "（无）"
echo "== java 进程 =="
jps -m 2>/dev/null | grep -a "ASMain" | head -2 || echo "（无）"
