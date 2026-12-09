#!/usr/bin/env bash
# 读 forensics 轮的解析声明
set -u
L="/home/zlc/payara-slim-bench/logs-wsl/vb-forensics.log"
ls -la "$L" 2>/dev/null | awk '{print "大小:", $5}'
grep -a "特性解析" "$L" 2>/dev/null | head -1 | head -c 350
echo
