#!/usr/bin/env bash
# 检查 applications 段与编码
set -u
DX="/home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml"
echo "== applications 段 =="
grep -a -A3 -B1 "applications" "$DX" | head -8
echo "== 文件编码（file）=="
file "$DX"
echo "== 非 ASCII 字节比例 =="
total=$(wc -c < "$DX")
nonascii=$(grep -acP '[\x80-\xff]' "$DX" 2>/dev/null || echo 0)
echo "total=$total  含非 ASCII 的行=$nonascii"
echo "== MiniXmlParser 视角: 复刻它的读法（JDK 默认编码读）=="
jdk=$(readlink -f /usr/bin/java | xargs dirname | xargs dirname)
echo "JDK: $jdk"
