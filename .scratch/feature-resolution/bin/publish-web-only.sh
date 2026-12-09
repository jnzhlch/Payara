#!/usr/bin/env bash
# 同步 verified web.properties → install 级并验证内容
set -u
V="D:/AIspace/Payara/.scratch/feature-resolution/verified-features/web.properties"
D="D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install/payara7/glassfish/config/features/web.properties"
cp "$V" "$D"
echo "websocket-api 在部署清单: $(grep -o 'feature.bundles=.*' "$D" | grep -ac websocket-api)"
echo "jar 总数: $(grep -o 'feature.bundles=.*' "$D" | tr ',' '\n' | grep -ac jar)"
