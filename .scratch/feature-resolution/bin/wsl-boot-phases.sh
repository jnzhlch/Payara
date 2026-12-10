#!/usr/bin/env bash
# 启动阶段分解 v2: server.log 的 timeMillis 毫秒字段做细分解（避免 JUL 文本解析）
# 分段: T0 → server.log 首行（JVM+launcher+Felix+HK2 早期）→ 各服务/监听事件 → 8080
set -u
RUN="/home/zlc/payara-slim-bench/install"
GF="$RUN/payara7/glassfish/bin/asadmin"
DOMDIR="$RUN/payara7/glassfish/domains"
LOG="$DOMDIR/bench/logs/server.log"
VB="/home/zlc/payara-slim-bench/logs-wsl/vb-phases.log"
MODE="${1:-cold}"

echo "== 启动（mode=$MODE）=="
{ jps -m 2>/dev/null | grep -a "ASMain" | awk '{print $1}'; } | while read -r pid; do
  kill -9 "$pid" 2>/dev/null
done
rm -f "$LOG"
[ "$MODE" = "cold" ] && rm -rf "$DOMDIR/bench/osgi-cache"
T0=$(date +%s%3N)
( sh "$GF" --interactive=false start-domain --verbose bench > "$VB" 2>&1 ) &
end=$(( T0 + 240000 ))
while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:8080/" 2>/dev/null; do
  [ "$(date +%s%3N)" -gt "$end" ] && { echo "8080 超时"; exit 1; }
  sleep 0.05
done
T_END=$(date +%s%3N)
echo "总耗时(8080 首响应): $(( T_END - T0 ))ms"
sleep 2
sh "$GF" --interactive=false stop-domain --host 127.0.0.1 bench > /dev/null 2>&1

echo "== 分解（server.log 毫秒字段, 相对 T0）=="
# 提取关键事件的 timeMillis 与事件名
grep -ao 'timeMillis: [0-9]*' "$LOG" | grep -ao '[0-9]*' > /tmp/wsl-log-ms.txt 2>/dev/null
FIRST=$(head -1 /tmp/wsl-log-ms.txt 2>/dev/null)
[ -z "$FIRST" ] && { echo "（server.log 无毫秒字段）"; exit 0; }
echo "段1 JVM+launcher+Felix+HK2早期（T0→server.log 首行）: $(( FIRST - T0 ))ms"
echo ""
echo "== 关键事件（相对 server.log 首行）=="
ev() {  # $1=事件名 $2=grep 模式
  local ms=$(grep -a "$2" "$LOG" | grep -ao 'timeMillis: [0-9]*' | grep -ao '[0-9]*' | tail -1)
  [ -n "$ms" ] && echo "  $1: +$(( ms - FIRST ))ms"
}
ev "policy provider 加载" "policy provider"
ev "HTTP 8080 监听" "8080"
ev "admin 4848 监听" "4848"
ev "JMX 连接器" "JMXStartupService"
ev "应用加载" "Loading application"
ev "启动统计(total)" "startup services("
echo "== 服务耗时 TOP（NCLS-CORE-00017）=="
grep -a "startup time :" "$LOG" | tail -30 | sed 's/.*\[\[//; s/|.*//' | grep -ao '[^[]*startup time : [0-9]*ms' | sort -t'(' -k3 -rn | head -12 | head -c 900
echo
echo "== 总计 =="
grep -a "startup services(" "$LOG" | tail -1 | grep -ao "startup services([0-9]*ms), total([0-9]*ms)"
