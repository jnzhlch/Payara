#!/usr/bin/env bash
# 读 vb-full 的启动段全文（97 行特性解析 → 卡点）
set -u
L="/home/zlc/payara-slim-bench/logs-wsl/vb-full.log"
echo "== 特性解析与 bundle 装载（97-150 行）=="
sed -n '97,150p' "$L" | grep -av "^\s*$" | head -c 1200
echo
echo "== SEVERE 消息体（151-178 行）=="
sed -n '151,178p' "$L" | grep -av "_ThreadID\|^\s*at \|^\s*$\|^\.\.\." | head -c 900
echo
