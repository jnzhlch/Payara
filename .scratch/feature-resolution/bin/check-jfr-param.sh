#!/usr/bin/env bash
# 核对 JFR 参数是否进了 domain.xml 与域 JVM 命令行
set -u
echo "== domain.xml 的 StartFlightRecording =="
grep -a "StartFlightRecording" /home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml | head -2 || echo "（domain.xml 无）"
echo "== vb-forensics 的 JVM 命令行含 JFR? =="
grep -ac "StartFlightRecording" /home/zlc/payara-slim-bench/logs-wsl/vb-forensics.log 2>/dev/null
echo "== jcmd 可用命令列表（域 JVM 609）=="
jcmd 609 help 2>&1 | head -6
