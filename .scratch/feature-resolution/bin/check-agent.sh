#!/usr/bin/env bash
# 宽搜 agent 相关行 + 恢复干净 jvm-options
set -u
DX="/home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml"
echo "== domain.xml 含 'agent' 的行 =="
grep -ain "agent" "$DX" | head -5
echo "== jvm-options 全部行 =="
grep -a "<jvm-options>" "$DX" | head -12
