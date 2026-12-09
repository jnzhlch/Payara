#!/usr/bin/env bash
# 查 WSL 侧配置的路径值形态
set -u
DOMDIR="/home/zlc/payara-slim-bench/install/domains"
echo "== osgi.properties 的路径值 =="
grep -a "Root\|root\|domain" "$DOMDIR/bench/config/osgi.properties" 2>/dev/null | grep -av "^#" | head -8
echo "== domain.xml 的 AIspace/install 残留 =="
grep -ao '[^<"]*payara-slim-bench[^<"]*' "$DOMDIR/bench/config/domain.xml" 2>/dev/null | head -5
echo "== asadmin --domaindir 实际传值 =="
echo "$DOMDIR"
ls -d "$DOMDIR/bench/config" 2>/dev/null && echo "域 config 目录存在 ✓"
