#!/usr/bin/env bash
# 查 WSL domain.xml 的 system-property 元素（第四声明通道嫌疑）
set -u
DX="/home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml"
echo "== system-property 元素（全部）=="
grep -an "system-property" "$DX" | head -12
echo "== 其中的 payara.feature =="
grep -a "payara.feature" "$DX" | head -6 || echo "（无）"
