#!/usr/bin/env bash
# WSL 侧: monitoring 关闭 + 核对（全部 WSL 路径）
set -u
DX="/home/zlc/payara-slim-bench/install/payara7/glassfish/domains/bench/config/domain.xml"
sed -i 's|<monitoring-service>|<monitoring-service monitoring-enabled="false">|g' "$DX"
echo "false 标记: $(grep -ac 'monitoring-enabled=\"false\"' "$DX")"
echo "== 现有 jvm-options CDS 参数行 =="
grep -ac "ArchiveClasses\|SharedArchive\|UnlockDiagnostic\|AllowArchiving" "$DX"
