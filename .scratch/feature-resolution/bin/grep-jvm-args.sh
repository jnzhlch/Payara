#!/usr/bin/env bash
# vb-full 的 JVM 命令行里搜 payara.feature 的 -D 注入
set -u
L="/home/zlc/payara-slim-bench/logs-wsl/vb-full.log"
echo "== JVM 命令行里的 payara.feature =="
grep -a "\-Dpayara.feature" "$L" | head -6
echo "== jvm-options 段 =="
grep -a "jvm-option" "$L" | head -3
echo "== 声明通道回显 =="
sed -n '95,99p' "$L"
