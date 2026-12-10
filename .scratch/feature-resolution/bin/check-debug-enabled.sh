#!/usr/bin/env bash
# 查 java-config 的 debug-enabled 属性（jdwp 是否激活）
set -u
DX="/home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml"
grep -ao '<java-config[^>]*>' "$DX" | head -2
echo "== 9009 端口监听（jdwp 激活证据）=="
ss -tlnp 2>/dev/null | grep -a 9009 | head -2 || netstat -tln 2>/dev/null | grep -a 9009 | head -2 || echo "（查询不到，域未运行）"
