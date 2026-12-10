#!/usr/bin/env bash
# web-slim 启动时间分解: 冷(cache 清)/热(cache 常驻)两形态, 提取 AppServerStartup 服务级统计
set -u
RUN="/home/zlc/payara-slim-bench/install"
GF="$RUN/payara7/glassfish/bin/asadmin"
DOMDIR="$RUN/payara7/glassfish/domains"
LOG="$DOMDIR/bench/logs/server.log"

boot_once() {  # $1=是否清 cache (yes/no) → 启动+等就绪+停, 统计留在 server.log
  { jps -m 2>/dev/null | grep -a "ASMain" | awk '{print $1}'; } | while read -r pid; do
    kill -9 "$pid" 2>/dev/null
  done
  [ "$1" = "yes" ] && rm -rf "$DOMDIR/bench/osgi-cache"
  ( sh "$GF" --interactive=false start-domain bench > /dev/null 2>&1 ) &
  end=$(( $(date +%s%3N) + 240000 ))
  while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:8080/" 2>/dev/null; do
    [ "$(date +%s%3N)" -gt "$end" ] && break
    sleep 0.05
  done
  sleep 3   # 让 PostStartup 服务完成并落统计日志
  sh "$GF" --interactive=false stop-domain --host 127.0.0.1 bench > /dev/null 2>&1
  sleep 4
}

extract() {  # 提取最近一轮的启动统计
  echo "== 服务级启动统计（NCLS-CORE-00017，按耗时排序）=="
  grep -a "startup time :" "$LOG" | tail -60 | sed 's/.*\[\[/  /' | grep -ao "[a-zA-Z0-9._-]* ([a-zA-Z-]*) startup time : .*ms" | sort -t'(' -k3 -rn | head -25
  echo "== 汇总行 =="
  grep -a "startup services(" "$LOG" | tail -1 | grep -ao "startup services([0-9]*ms), total([0-9]*ms)"
}

echo "== 冷启动（cache 清）=="
boot_once yes
extract
echo
echo "== 热启动（cache 常驻）=="
boot_once no
extract
echo "== 完成 =="
