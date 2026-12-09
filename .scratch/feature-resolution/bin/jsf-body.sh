#!/usr/bin/env bash
# 抓 JSP 200 响应的完整 body（确认 JSP-OK 渲染而非空壳）
set -u
RUN="D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census"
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
echo "== 等 45s（JSP 编译）=="
sleep 45
BODY=$(curl -s --max-time 60 "http://127.0.0.1:8080/jsp-test2/index.jsp")
echo "BODY: $(echo "$BODY" | head -c 200)"
echo "$BODY" | grep -aq "JSP-OK" && echo "== ✓ JSP-OK 渲染成功 ==" || echo "== body 未见 JSP-OK =="
sh "$GF" --interactive=false stop-domain --host 127.0.0.1 --domaindir "$DOMDIR" bench > /dev/null 2>&1
{ jps -m 2>/dev/null | grep -F "bench" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null
done
echo "== 完成 =="
