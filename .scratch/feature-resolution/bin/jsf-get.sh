#!/usr/bin/env bash
# 补测: jsf 域下再启一次并抓完整响应体（确认 JSF-OK 渲染）
set -u
PROG="D:/AIspace/Payara/.scratch/feature-resolution"
RUN="$PROG/runs/m1-census"
DOMAIN="bench"
GF="$RUN/install/payara7/glassfish/bin/asadmin"
DOMDIR="$RUN/install/domains"
{ jps -m 2>/dev/null | grep -F "bench" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null
done
rm -rf "$DOMDIR/bench/osgi-cache"
( sh "$GF" --interactive=false start-domain --domaindir "$DOMDIR" bench > /dev/null 2>&1 ) &
end=$(( $(date +%s%3N) + 180000 ))
while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:4848" 2>/dev/null; do
  [ "$(date +%s%3N)" -gt "$end" ] && { echo "4848 未就绪"; exit 1; }
  sleep 0.2
done
sh "$GF" --interactive=false undeploy jsf-test > /dev/null 2>&1
sh "$GF" --interactive=false deploy --force=true "$PROG/work/jsf-test2.war" > /dev/null 2>&1
sleep 3
echo "== 完整响应 =="
curl -s --max-time 15 "http://127.0.0.1:8080/jsf-test2/index.xhtml"
echo
sh "$GF" --interactive=false stop-domain --host 127.0.0.1 --domaindir "$DOMDIR" bench > /dev/null 2>&1
{ jps -m 2>/dev/null | grep -F "bench" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null
done
echo "== 完成 =="
