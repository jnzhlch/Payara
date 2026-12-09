#!/usr/bin/env bash
# 读 verbose 启动日志原文
set -u
echo "== /tmp/wsl-verbose2.log =="
cat /tmp/wsl-verbose2.log 2>/dev/null | head -c 1200
echo
echo "== 域目录内容 =="
ls "D:/AIspace/Payara" > /dev/null 2>&1
ls /home/zlc/payara-slim-bench/install/payara7/glassfish/domains/bench/ 2>/dev/null | head -6
