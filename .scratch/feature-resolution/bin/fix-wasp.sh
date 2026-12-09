#!/usr/bin/env bash
# 修复 web.properties: wasp.jar 真正插入 bundles 行（v4 的 sed 因 v3 已插入 tyrus 而未匹配）
set -u
F="D:/AIspace/Payara/.scratch/feature-resolution/verified-features/web.properties"
sed -i "s/war-util.jar,tyrus-container-servlet.jar,web-cli.jar/war-util.jar,wasp.jar,tyrus-container-servlet.jar,web-cli.jar/" "$F"
echo "bundles 行 wasp: $(grep -o 'feature.bundles=.*' "$F" | grep -ac wasp)"
echo "jar 总数: $(grep -o 'feature.bundles=.*' "$F" | tr ',' '\n' | grep -ac jar)"
cp "$F" "D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install/payara7/glassfish/config/features/web.properties"
echo "已同步 install 级"
