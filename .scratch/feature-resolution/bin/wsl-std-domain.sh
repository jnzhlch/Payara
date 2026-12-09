#!/usr/bin/env bash
# 域挪到 Payara 惯例位置（glassfish/domains/bench）, asadmin 默认发现, 不传 --domaindir
set -u
RUN="/home/zlc/payara-slim-bench/install"
GF="$RUN/payara7/glassfish/bin/asadmin"
OLD="$RUN/domains/bench"
NEW="$RUN/payara7/glassfish/domains/bench"
[ -d "$NEW" ] || mkdir -p "$RUN/payara7/glassfish/domains" && cp -r "$OLD" "$NEW"
rm -rf "$NEW/osgi-cache"
echo "== 域已就位: $NEW =="
echo "== 默认 start-domain（不传 --domaindir）=="
( sh "$GF" --interactive=false start-domain --verbose bench > /tmp/wsl-verbose2.log 2>&1 ) &
end=$(( $(date +%s%3N) + 240000 ))
while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:4848" 2>/dev/null; do
  [ "$(date +%s%3N)" -gt "$end" ] && {
    echo "4848 未就绪"
    echo "-- verbose 输出尾部 --"
    tail -10 /tmp/wsl-verbose2.log | grep -av "^\s*at " | head -c 700
    exit 1
  }
  sleep 0.2
done
echo "4848 就绪！"
sleep 5
echo "== 8080 =="
curl -s --max-time 5 "http://127.0.0.1:8080/hello2/hello" | head -c 150
echo
sh "$GF" --interactive=false stop-domain --host 127.0.0.1 bench > /dev/null 2>&1
{ jps -m 2>/dev/null | grep -F "bench" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null
done
echo "== 完成 =="
