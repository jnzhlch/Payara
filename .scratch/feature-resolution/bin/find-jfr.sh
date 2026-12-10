#!/usr/bin/env bash
# 找 jfr 归档实际落点 + 启动日志里的 JFR 痕迹
set -u
echo "== boot.jfr 全盘找 =="
find /home/zlc/payara-slim-bench -name "*.jfr" -newer /home/zlc/payara-slim-bench/install/payara7/glassfish/domains 2>/dev/null | head -3
find /home/zlc -maxdepth 2 -name "boot.jfr" 2>/dev/null | head -3
echo "== jfr-boot.log 的 JFR/错误行 =="
grep -ai "flight\|jfr\|recording\|error\|warning" /home/zlc/payara-slim-bench/logs-wsl/jfr-boot.log 2>/dev/null | head -5 | head -c 500
echo
echo "== 域 JVM 是否还在（dumponexit 未触发?）=="
jps -m 2>/dev/null | grep -a "ASMain" | head -2 || echo "（无）"
