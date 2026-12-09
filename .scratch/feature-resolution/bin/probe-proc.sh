#!/usr/bin/env bash
# 进程状态诊断: tasklist java / jps / 命令行匹配
set -u
echo "== tasklist java 进程 =="
tasklist 2>/dev/null | grep -ai "java" | head -6
echo "== jps -l（10s 看门狗）=="
jps -l 2>/dev/null | head -6 &
JP=$!
sleep 10
kill $JP 2>/dev/null
echo "== wmic 匹配 bench 命令行 =="
wmic process where "name='java.exe'" get processid,commandline 2>/dev/null | grep -a "bench" | head -3 | head -c 400
echo
