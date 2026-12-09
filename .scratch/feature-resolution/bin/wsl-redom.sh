#!/usr/bin/env bash
# 重置 WSL domain.xml: Windows 原版 + 仅路径替换（不删 application 行——此前删行坏过文件）
set -u
WSRC="/mnt/d/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install/domains/bench/config/domain.xml"
DX="/home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml"
DST="/home/zlc/payara-slim-bench/install"
cp "$WSRC" "$DX"
WINP='D:\AIspace\Payara\.scratch\feature-resolution\runs\m1-census\install'
WINP_ESC="${WINP//\\/\\\\}"
WINP2='D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install'
sed -i "s|$WINP_ESC|$DST|g; s|$WINP2|$DST|g" "$DX"
echo "== 完整性 =="
echo "domain 闭: $(grep -ac '</domain>' "$DX")  大小: $(wc -c < "$DX")"
echo "== 探针（实例 bench / server 双测）=="
CP="/tmp:/home/zlc/payara-slim-bench/install/payara7/glassfish/modules/common-util.jar"
for inst in bench server; do
  echo -n "实例 $inst: "
  java -cp "$CP" ParserProbe "$DX" "$inst" 2>&1 | head -1
done
