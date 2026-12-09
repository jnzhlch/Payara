#!/usr/bin/env bash
# 读 SEVERE 消息体（NCLS-CORE-00043 = Cannot start container）
set -u
L="/home/zlc/payara-slim-bench/logs-wsl/vb-full.log"
sed -n '151,168p' "$L" | grep -av "_ThreadID\|^\s*at " | head -c 700
echo
echo "== 域级 osgi.properties 当前声明 =="
grep -a "^payara.feature" "/home/zlc/payara-slim-bench/install/domains/bench/config/osgi.properties"
echo "== domain.xml 的 featureManager =="
grep -a "feature-manager" "/home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml"
