#!/usr/bin/env bash
# web-slim 解除 cdi 边实验: web-slim.properties 去 feature.dependencies=cdi → 重跑 decouple-verify
set -u
F="D:/AIspace/Payara/.scratch/feature-resolution/verified-features/web-slim.properties"
sed -i '/^feature.dependencies=cdi$/d' "$F"
grep -c "feature.dependencies" "$F" | { read -r n; echo "dependencies 行: $n（0=已解除）"; }
cp "$F" "D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install/payara7/glassfish/config/features/web-slim.properties"
echo "已同步 install 级"
