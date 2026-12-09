#!/usr/bin/env bash
# 检查 WSL 侧 domain.xml 完整性
set -u
DX="/home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml"
echo "== 大小/行数 =="
ls -la "$DX" | awk '{print $5}'; wc -l "$DX"
echo "== 头 3 行 =="
head -3 "$DX"
echo "== 尾 3 行 =="
tail -3 "$DX"
echo "== 开闭标签统计 =="
echo "domain 开: $(grep -ac '<domain' "$DX")  domain 闭: $(grep -ac '</domain>' "$DX")"
echo "applications 开: $(grep -ac '<applications' "$DX")  闭: $(grep -ac '</applications>' "$DX")"
echo "application 元素行: $(grep -ac '<application ' "$DX")"
