#!/usr/bin/env bash
# 实例名还原 server + 真实 start-domain 验证
set -u
DX="/home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml"
RUN="/home/zlc/payara-slim-bench/install"
GF="$RUN/payara7/glassfish/bin/asadmin"
DOMDIR="$RUN/install/domains"
sed -i 's/name="bench"/name="server"/g' "$DX"
echo "还原后 server 元素: $(grep -ac '<server config-ref=\"server-config\" name=\"server\">' "$DX")"
rm -rf "$DOMDIR/bench/osgi-cache"
echo "== 真实 start-domain =="
( sh "$GF" --interactive=false start-domain --domaindir "$DOMDIR" bench > /tmp/wsl-boot2.log 2>&1 ) &
end=$(( $(date +%s%3N) + 240000 ))
while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:4848" 2>/dev/null; do
  [ "$(date +%s%3N)" -gt "$end" ] && {
    echo "4848 未就绪"
    echo "-- boot 输出 --"; tail -6 /tmp/wsl-boot2.log
    echo "-- server.log 尾部 --"; tail -8 "$DOMDIR/bench/logs/server.log" 2>/dev/null | grep -av "^\s*at " | head -c 600
    exit 1
  }
  sleep 0.2
done
echo "4848 就绪！"
echo "== 8080 =="
curl -s -o /dev/null -w "%{http_code}" --max-time 5 "http://127.0.0.1:8080/" 2>/dev/null
echo
sh "$GF" --interactive=false stop-domain --host 127.0.0.1 --domaindir "$DOMDIR" bench > /dev/null 2>&1
{ jps -m 2>/dev/null | grep -F "bench" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null
done
echo "== 完成 =="
