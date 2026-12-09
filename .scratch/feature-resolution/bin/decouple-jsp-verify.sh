#!/usr/bin/env bash
# 解耦正向验证第 2 步: web-slim + jsp 特性 → JSP 渲染恢复（JSP-OK）
set -u
PROG="D:/AIspace/Payara/.scratch/feature-resolution"
RUN="$PROG/runs/m1-census"
GF="$RUN/install/payara7/glassfish/bin/asadmin"
DOMDIR="$RUN/install/domains"
FEAT="$DOMDIR/bench/config/features"
WAR="$PROG/work/jsp-test2.war"

cp "$PROG/verified-features/jsp.properties" "$FEAT/jsp.properties" 2>/dev/null
{ jps -m 2>/dev/null | grep -F "bench" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null
done
rm -rf "$DOMDIR/bench/osgi-cache"
OP="$DOMDIR/bench/config/osgi.properties"
grep -v "^payara\.feature\." "$OP" > "$OP.tmp"
printf 'payara.feature.web-slim=true\npayara.feature.jsp=true\npayara.feature.admin-rest=true\n' >> "$OP.tmp"
mv "$OP.tmp" "$OP"
( sh "$GF" --interactive=false start-domain --domaindir "$DOMDIR" bench > /dev/null 2>&1 ) &
end=$(( $(date +%s%3N) + 180000 ))
while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:4848" 2>/dev/null; do
  [ "$(date +%s%3N)" -gt "$end" ] && { echo "4848 未就绪"; exit 1; }
  sleep 0.2
done
echo "== 启动期自动加载持久化登记的 jsp-test2（等待 JSP 首次编译）=="
echo "== 等待 JSP 首次编译 =="
sleep 45
echo "== web-slim+jsp 域 GET /jsp-test2/index.jsp =="
CODE=$(curl -s -w "|HTTP%{http_code}" --max-time 60 "http://127.0.0.1:8080/jsp-test2/index.jsp")
echo "HTTP=$(echo "$CODE" | grep -ao 'HTTP[0-9]*')"
echo "BODY: $(echo "$CODE" | head -c 200)"
sh "$GF" --interactive=false stop-domain --host 127.0.0.1 --domaindir "$DOMDIR" bench > /dev/null 2>&1
{ jps -m 2>/dev/null | grep -F "bench" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null
done
echo "== 完成 =="
