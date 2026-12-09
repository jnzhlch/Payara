#!/usr/bin/env bash
# WSL 侧两份 osgi.properties 的 payara.feature 声明核对
set -u
echo "== install 级 =="
grep -a "^payara.feature" "/home/zlc/payara-slim-bench/install/payara7/glassfish/config/osgi.properties" 2>/dev/null || echo "（无声明）"
echo "== 域级 =="
grep -a "^payara.feature" "/home/zlc/payara-slim-bench/install/domains/bench/config/osgi.properties" 2>/dev/null || echo "（无声明）"
echo "== domain.xml featureManager =="
grep -a "feature-manager" "/home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml" 2>/dev/null || echo "（无）"
echo "== JVM -D 通道（domain.xml jvm-options 里 payara.feature）=="
grep -a "payara.feature" "/home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml" 2>/dev/null | head -5 || echo "（无）"
