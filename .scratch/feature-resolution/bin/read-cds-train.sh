#!/usr/bin/env bash
# 读 CDS 训练日志的告警/错误
set -u
echo "== /tmp/cds-train.log 尾部 20 行 =="
tail -20 /tmp/cds-train.log 2>/dev/null | grep -av "^\s*at \|^\s*$" | head -c 900
echo
echo "== CDS/archive 相关行 =="
grep -ai "cds\|archive\|shared\|UnlockDiagnostic" /tmp/cds-train.log 2>/dev/null | head -5
echo "== domain.xml 的 CDS 参数现状 =="
grep -a "ArchiveClasses\|SharedArchive" /home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml | head -3
