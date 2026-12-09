#!/usr/bin/env bash
# 取证: WSL 内域 JVM 活着时 jcmd dump 系统属性, 看 payara.feature 的实际值
set -u
RUN="/home/zlc/payara-slim-bench/install"
GF="$RUN/payara7/glassfish/bin/asadmin"
DOMDIR="$RUN/payara7/glassfish/domains"
echo "== 预清声明（域级=web-slim,admin-rest；install 级清零）=="
OP="$DOMDIR/bench/config/osgi.properties"
grep -v "^payara\.feature\." "$OP" > "$OP.tmp"
printf 'payara.feature.web-slim=true\npayara.feature.admin-rest=true\n' >> "$OP.tmp"
mv "$OP.tmp" "$OP"
IP="$RUN/payara7/glassfish/config/osgi.properties"
grep -v "^payara\.feature\." "$IP" > "$IP.new" 2>/dev/null && mv "$IP.new" "$IP" || true
rm -rf "$DOMDIR/bench/osgi-cache"

echo "== 后台启动 =="
( sh "$GF" --interactive=false start-domain --verbose bench > /home/zlc/payara-slim-bench/logs-wsl/vb-forensics.log 2>&1 ) &
end=$(( $(date +%s%3N) + 200000 ))
PID=""
while [ "$(date +%s%3N)" -lt "$end" ]; do
  PID=$(jps -m 2>/dev/null | grep -aE "ASMain|glassfish" | grep -av "jps" | awk '{print $1}' | head -1)
  [ -n "$PID" ] && break
  sleep 1
done
echo "域 JVM pid=$PID"
[ -n "$PID" ] || { echo "（未找到域 JVM）"; sh "$GF" --interactive=false stop-domain --host 127.0.0.1 bench > /dev/null 2>&1; exit 1; }

echo "== 等 30s（launcher 完成 props 注入与解析）=="
sleep 30
echo "== jcmd VM.system_properties 的 payara.feature =="
jcmd "$PID" VM.system_properties 2>&1 | grep -a "payara.feature" | head -8
echo "== jcmd 失败时兜底: jinfo =="
jinfo "$PID" 2>/dev/null | grep -a "payara.feature" | head -8
echo "== 停域 =="
sh "$GF" --interactive=false stop-domain --host 127.0.0.1 bench > /dev/null 2>&1
sleep 3
jps -m 2>/dev/null | grep -F "glassfish.jar" | awk '{print $1}' | while read -r pid; do
  kill -9 "$pid" 2>/dev/null
done
echo "== 完成 =="
