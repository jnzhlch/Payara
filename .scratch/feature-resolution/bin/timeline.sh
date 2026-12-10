#!/usr/bin/env bash
# 对时: 全部关键文件的修改时间（判断证据的先后）
set -u
echo "== WSL 侧文件 =="
ls -la --time-style="+%m-%d %H:%M:%S" \
  /home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml \
  /home/zlc/payara-slim-bench/install/domains/bench/config/osgi.properties \
  /home/zlc/payara-slim-bench/install/payara7/glassfish/config/osgi.properties \
  /home/zlc/payara-slim-bench/logs-wsl/vb-full.log \
  /home/zlc/payara-slim-bench/logs-wsl/vb-forensics.log \
  /home/zlc/payara-slim-bench/install/domains/bench/logs/server.log \
  2>/dev/null | awk '{print $6, $7, $8, $NF}'
echo "== featureManager 现状（WSL domain.xml）=="
grep -ac "feature-manager" "/home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml" || echo 0
echo "== vb-forensics 的解析行（时间戳）=="
grep -a "特性解析" /home/zlc/payara-slim-bench/logs-wsl/vb-forensics.log 2>/dev/null | grep -ao "Dec [0-9]*, 2026 [0-9:]* [AP]M" | head -1
echo "== vb-full 的解析行（时间戳）=="
grep -a "特性解析" /home/zlc/payara-slim-bench/logs-wsl/vb-full.log 2>/dev/null | grep -ao "Dec [0-9]*, 2026 [0-9:]* [AP]M" | head -1
