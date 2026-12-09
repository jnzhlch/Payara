#!/usr/bin/env bash
# 全量对照: 无声明(全量 344 bundle)域部署 jsf-test2 → 判定 JSF 404 是否基线问题
set -u
RUN="D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census"
DOMAIN="bench"
GF="$RUN/install/payara7/glassfish/bin/asadmin"
DOMDIR="$RUN/install/domains"
WAR="D:/AIspace/Payara/.scratch/feature-resolution/work/jsf-test2.war"

{ jps -m 2>/dev/null | grep -F "bench" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null
done
rm -rf "$DOMDIR/bench/osgi-cache"
OP="$DOMDIR/bench/config/osgi.properties"
grep -v "^payara\.feature\." "$OP" > "$OP.new" && mv "$OP.new" "$OP"
( sh "$GF" --interactive=false start-domain --domaindir "$DOMDIR" bench > /dev/null 2>&1 ) &
end=$(( $(date +%s%3N) + 240000 ))
while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:4848" 2>/dev/null; do
  [ "$(date +%s%3N)" -gt "$end" ] && { echo "4848 未就绪"; exit 1; }
  sleep 0.2
done
sh "$GF" --interactive=false undeploy jsf-test2 > /dev/null 2>&1
sh "$GF" --interactive=false deploy --force=true "$WAR" > /tmp/jsf-full-deploy.out 2>&1
sleep 3
echo "== 全量域 GET /jsf-test2/index.xhtml =="
curl -s --max-time 15 "http://127.0.0.1:8080/jsf-test2/index.xhtml" | head -c 300
echo
sh "$GF" --interactive=false stop-domain --host 127.0.0.1 --domaindir "$DOMDIR" bench > /dev/null 2>&1
{ jps -m 2>/dev/null | grep -F "bench" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null
done
echo "== 完成 =="
