#!/usr/bin/env bash
# forensics 轮的解析行原文（行号提取）
set -u
L="/home/zlc/payara-slim-bench/logs-wsl/vb-forensics.log"
N=$(grep -an "applyTo" "$L" 2>/dev/null | head -1 | cut -d: -f1)
[ -n "$N" ] && sed -n "${N}p;$((N+1))p" "$L" | head -c 400
echo
