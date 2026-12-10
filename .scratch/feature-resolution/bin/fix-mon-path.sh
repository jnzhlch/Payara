#!/usr/bin/env bash
# 修正 disable-monitoring.sh 的 domain.xml 路径（标准位置 glassfish/domains）
set -u
S="D:/AIspace/Payara/.scratch/feature-resolution/bin/disable-monitoring.sh"
sed -i 's|DX="/home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml"|DX="/home/zlc/payara-slim-bench/install/payara7/glassfish/domains/bench/config/domain.xml"|' "$S"
echo "修正后 DX 行: $(grep -ao 'DX="[^"]*"' "$S" | head -1)"
echo "== 修正 monitoring-enabled（标准位置 domain.xml）=="
DX="/home/zlc/payara-slim-bench/install/payara7/glassfish/domains/bench/config/domain.xml"
sed -i 's|<monitoring-service>|<monitoring-service monitoring-enabled="false">|g' "$DX"
grep -ac 'monitoring-enabled="false"' "$DX" | { read -r n; echo "  false 标记: $n"; }
