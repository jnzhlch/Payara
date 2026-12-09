#!/usr/bin/env bash
# WSL 侧日志关键字提取
set -u
LOG="/home/zlc/payara-slim-bench/install/domains/bench/logs/server.log"
echo "== server.log 大小 =="
ls -la "$LOG" 2>/dev/null | awk '{print $5}'
echo "== 特性解析回显 =="
grep -a "bundle" "$LOG" 2>/dev/null | tail -2 | head -c 300
echo
echo "== SEVERE 计数 =="
grep -ac "严重\|SEVERE" "$LOG" 2>/dev/null
echo "== vb-full 的 SEVERE/解析行 =="
grep -a "严重\|SEVERE\|特性解析" /tmp/wsl-vb-full.log 2>/dev/null | tail -3 | head -c 500
echo
