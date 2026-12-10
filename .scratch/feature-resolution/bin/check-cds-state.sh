#!/usr/bin/env bash
# CDS 实验状态核对: 归档文件/训练日志告警/domain.xml 参数/本轮解析声明
set -u
echo "== 归档文件 =="
ls -la /home/zlc/payara-slim-bench/web-slim.jsa 2>/dev/null | awk '{print $5, $NF}' || echo "（未生成）"
echo "== 训练日志的 CDS/告警行 =="
grep -ai "cds\|archive\|shared\|warning\|unable" /home/zlc/payara-slim-bench/logs-wsl/cds-train.log 2>/dev/null | head -4 | head -c 500
echo
echo "== domain.xml CDS 参数现状 =="
grep -a "ArchiveClasses\|SharedArchive\|UnlockDiagnostic" /home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml | head -3 || echo "（无参数）"
echo "== 本轮解析声明 =="
grep -a "特性解析" /home/zlc/payara-slim-bench/logs-wsl/cds-train.log 2>/dev/null | head -1 | head -c 250
echo
echo "== 本轮 total =="
grep -a "startup services(" /home/zlc/payara-slim-bench/install/domains/bench/logs/server.log | tail -1 | grep -ao "total([0-9]*ms)"
