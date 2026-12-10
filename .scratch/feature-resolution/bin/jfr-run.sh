#!/usr/bin/env bash
# JFR 轮: 杀残留 → 启动（JFR 录制中）→ 活体 dump → 停域
set -u
RUN="/home/zlc/payara-slim-bench/install"
GF="$RUN/payara7/glassfish/bin/asadmin"
JFR="/home/zlc/payara-slim-bench/logs-wsl/boot.jfr"
rm -rf "$RUN/payara7/glassfish/domains/bench/osgi-cache"
{ jps -m 2>/dev/null | grep -a "ASMain" | awk '{print $1}'; } | while read -r pid; do
  kill -9 "$pid" 2>/dev/null
done
T0=$(date +%s%3N)
( sh "$GF" --interactive=false start-domain bench > /home/zlc/payara-slim-bench/logs-wsl/jfr-boot.log 2>&1 ) &
end=$(( T0 + 300000 ))
while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:8080/" 2>/dev/null; do
  [ "$(date +%s%3N)" -gt "$end" ] && { echo "8080 超时"; exit 1; }
  sleep 0.1
done
T8080=$(date +%s%3N)
echo "8080 就绪: $(( T8080 - T0 ))ms"
PID=$(jps -m 2>/dev/null | grep -a "ASMain" | awk '{print $1}' | head -1)
echo "域 JVM pid=$PID"
sleep 3
echo "== 活体 JFR.dump =="
jcmd "$PID" JFR.dump filename="$JFR" 2>&1 | head -2
ls -la "$JFR" 2>/dev/null | awk '{print "jfr 大小:", $5}'
echo "== jfr summary =="
jfr summary "$JFR" 2>&1 | head -20
echo "== 停域 =="
sh "$GF" --interactive=false stop-domain --host 127.0.0.1 bench > /dev/null 2>&1
sleep 4
jps -m 2>/dev/null | grep -a "ASMain" | awk '{print $1}' | while read -r pid; do
  kill -9 "$pid" 2>/dev/null
done
echo "== 完成 =="
