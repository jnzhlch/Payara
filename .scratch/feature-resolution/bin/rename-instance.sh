#!/usr/bin/env bash
# WSL 域实例名修正: server → bench（start-domain bench 按实例名查找）
set -u
DX="/home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml"
sed -i 's/name="server"/name="bench"/g' "$DX"
echo "改名后: $(grep -ac 'name="bench"' "$DX") 处 name=bench"
grep -a "<server config-ref" "$DX" | head -1
echo "== 探针验证（实例名 bench）=="
mvn_unused=0
# 复用 /tmp 已编译探针: ParserProbe <domain.xml> <instanceName>
java -cp "/tmp:/home/zlc/payara-slim-bench/install/payara7/glassfish/modules/common-util.jar" ParserProbe "$DX" bench 2>&1 | head -6
