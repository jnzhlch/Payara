#!/usr/bin/env bash
# 读 WSL 侧 server.log 与 boot 日志（独立清理版）
set -u
LOG="/home/zlc/payara-slim-bench/install/domains/bench/logs/server.log"
BOOT="/tmp/wsl-boot2.log"
echo "== WSL server.log $(ls -la "$LOG" 2>/dev/null | awk '{print $5}') 字节 =="
tail -c 3000 "$LOG" 2>/dev/null > /tmp/wsl-log-tail.txt
grep -av "^\s*at \|^\s*$\|^\.\.\." /tmp/wsl-log-tail.txt | tail -10 | head -c 900
echo
echo "== boot 日志 =="
cat "$BOOT" 2>/dev/null | head -c 400
echo
