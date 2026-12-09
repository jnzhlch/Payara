#!/usr/bin/env bash
# 检查 WSL domain.xml 的 servers/configs 段
set -u
DX="/home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml"
echo "== servers 段 =="
grep -aA3 "<servers>" "$DX" | head -6
echo "== configs 段 =="
grep -a "<config name=" "$DX" | head -3
echo "== domain.xml 与 Windows 源对比 =="
WSRC="/mnt/d/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install/domains/bench/config/domain.xml"
echo "WSL: $(wc -c < "$DX")  Windows 源: $(wc -c < "$WSRC")"
echo "servers 段（Windows 源）:"
grep -aA3 "<servers>" "$WSRC" | head -5
