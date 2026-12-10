#!/usr/bin/env bash
# 读训练轮日志（vb）的尾部与解析行
set -u
L="/home/zlc/payara-slim-bench/logs-wsl/cds-train3.log"
echo "== 大小: $(ls -la "$L" 2>/dev/null | awk '{print $5}') =="
echo "== FeatureResolver 解析行 =="
N=$(grep -an "applyTo" "$L" 2>/dev/null | head -1 | cut -d: -f1)
[ -n "$N" ] && sed -n "${N}p;$((N+1))p" "$L" | head -c 350
echo
echo "== 尾部 15 行（错误段）=="
tail -15 "$L" 2>/dev/null | grep -av "^\s*at \|^\s*$\|^\.\.\." | tail -8 | head -c 700
echo
