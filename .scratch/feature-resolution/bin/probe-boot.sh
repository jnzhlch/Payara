#!/usr/bin/env bash
# 卡点诊断: 最新 slim-boot 日志 + 进程 + 端口
set -u
echo "== slim-boot 日志 =="
ls -t /tmp/slim-boot-*.log 2>/dev/null | head -1
LATEST=$(ls -t /tmp/slim-boot-*.log 2>/dev/null | head -1)
[ -n "$LATEST" ] && tail -8 "$LATEST" | grep -av "^\s*$" | head -c 500
echo
echo "== java 进程 =="
tasklist 2>/dev/null | grep -ai "java.exe" | awk '{print $2}' | head -5
echo "== 8080/4848 监听 =="
netstat -ano 2>/dev/null | grep -aE ":8080|:4848" | grep -ai listen | head -3 || echo "（无）"
