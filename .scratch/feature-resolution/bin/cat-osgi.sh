#!/usr/bin/env bash
# 域级 osgi.properties 全文（找变体声明键）
set -u
OP="/home/zlc/payara-slim-bench/install/domains/bench/config/osgi.properties"
echo "== 全文（$(wc -c < "$OP") 字节, $(wc -l < "$OP") 行）=="
cat "$OP"
echo "== payara 不分大小写任意位置 =="
grep -ain "payara.feature" "$OP" | head -6
echo "== install 级全文同查 =="
IP="/home/zlc/payara-slim-bench/install/payara7/glassfish/config/osgi.properties"
grep -ain "payara.feature" "$IP" | head -6
