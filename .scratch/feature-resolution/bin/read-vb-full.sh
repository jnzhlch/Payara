#!/usr/bin/env bash
# 读 vb-full 日志全文关键段
set -u
L="/home/zlc/payara-slim-bench/logs-wsl/vb-full.log"
echo "== 大小 =="
ls -la "$L" 2>/dev/null | awk '{print $5}'
echo "== 行数 =="
wc -l < "$L" 2>/dev/null
echo "== FeatureResolver/解析行 =="
grep -an "FeatureResolver\|bundle\|解析" "$L" 2>/dev/null | head -4
echo "== SEVERE/异常 =="
grep -an "SEVERE\|严重\|Exception\|Error" "$L" 2>/dev/null | head -5
echo "== 尾部 12 行 =="
tail -12 "$L" 2>/dev/null | grep -av "^\s*at " | head -c 600
echo
