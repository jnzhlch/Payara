#!/usr/bin/env bash
# 读 WSL 启动日志原文
set -u
echo "== /tmp/wsl-boot.log 大小与尾部 =="
ls -la /tmp/wsl-boot.log 2>/dev/null
tail -20 /tmp/wsl-boot.log 2>/dev/null
echo "== 域进程 =="
jps -m 2>/dev/null | head -5 || echo "（jps 无输出）"
ps aux 2>/dev/null | grep -a java | grep -av grep | head -3 | head -c 300
echo
