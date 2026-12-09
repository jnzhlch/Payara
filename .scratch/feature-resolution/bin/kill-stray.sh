#!/usr/bin/env bash
# 强杀所有非 VSCode 的 java 进程（VSCode 语言服务器 PID 动态排除）
set -u
declare -A KEEP
KEEP[18344]=1   # vscode java language server（当前实例）
for pid in $(tasklist 2>/dev/null | grep -ai "java.exe" | awk '{print $2}'); do
  if [ -z "${KEEP[$pid]:-}" ]; then
    echo "强杀 java PID=$pid"
    taskkill //F //PID "$pid" 2>/dev/null
  fi
done
sleep 2
echo "== 剩余 java =="
tasklist 2>/dev/null | grep -ai "java.exe" | awk '{print $2}' | head -4
