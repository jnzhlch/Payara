#!/usr/bin/env bash
# 修复: 1) 查并报告 -javaagent  2) 清理重复 Unlock 行  3) 恢复单组 CDS 参数
set -u
DX="/home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml"
echo "== -javaagent 行 =="
grep -a "javaagent" "$DX" | head -3 || echo "（无 agent）"
echo "== CDS 参数现状（含重复）=="
grep -a "UnlockDiagnostic\|ArchiveClasses\|SharedArchive" "$DX"
echo "== 清理: 去重 Unlock 行 =="
awk 'BEGIN{seen=0} /-XX:\+UnlockDiagnosticVMOptions/{seen++; if(seen>1) next} {print}' "$DX" > "$DX.tmp" && mv "$DX.tmp" "$DX"
grep -ac "UnlockDiagnostic" "$DX" | { read -r n; echo "  Unlock 行数: $n"; }
