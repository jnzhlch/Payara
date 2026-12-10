#!/usr/bin/env bash
# 训练日志全文 + domain.xml 完整性
set -u
echo "== cds-train3.log 全文（306 字节）=="
cat /home/zlc/payara-slim-bench/logs-wsl/cds-train3.log 2>/dev/null
echo
echo "== domain.xml 完整性 =="
DX="/home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml"
echo "大小: $(wc -c < "$DX")  domain 闭: $(grep -ac '</domain>' "$DX")  monitoring-service: $(grep -ac '<monitoring-service' "$DX")"
echo "== 域 JVM 手工带 CDS 参数前台启动（30s 抓输出）=="
JSA="/home/zlc/payara-slim-bench/web-slim.jsa"
GF="/home/zlc/payara-slim-bench/install/payara7/glassfish/bin/asadmin"
timeout 30 sh "$GF" --interactive=false start-domain --verbose bench 2>&1 | grep -av "^\s*at \|JVM invocation\|^-XX\|^--add\|^-Djavax\|^\[#" | head -c 800
echo
echo "== 30s 后杀 =="
jps -m 2>/dev/null | grep -a "ASMain" | awk '{print $1}' | while read -r pid; do kill -9 "$pid" 2>/dev/null; done
