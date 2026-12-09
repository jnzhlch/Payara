#!/usr/bin/env bash
# web-slim vs web 启动收益交替测量（特性化细化 2026-12-09）
# 口径: 发出启动命令 → http://127.0.0.1:8080/ 首次响应墙钟(ms)——与 bench.sh 一致
# 设计: A/B 严格交替（对冲本机双峰噪声）, 每轮切声明+清 cache+启动+计时+停
#   A = web-slim,admin-rest（21+30 jar 纯 servlet 核心）
#   B = web,admin-rest（37+30 jar 全功能 web）
# 输出: 各侧每轮 ms + 中位数 + cache bundle 数对比
# 用法: slim-bench.sh [每侧轮数]   （默认 5; hello2 应用登记须已持久化——decouple-verify 跑过即有）
set -u
RUN="D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census"
DOMAIN="bench"
GF="$RUN/install/payara7/glassfish/bin/asadmin"
DOMDIR="$RUN/install/domains"
OP="$DOMDIR/$DOMAIN/config/osgi.properties"
ROUNDS="${1:-5}"

now_ms() { date +%s%3N; }
stop_dom() {  # 停域: stop-domain 后台跑（可能挂）, 6s 后强杀残留
  sh "$GF" --interactive=false stop-domain --host 127.0.0.1 --domaindir "$DOMDIR" "$DOMAIN" > /tmp/slim-stop-$$.log 2>&1 &
  sleep 6
  { jps -m 2>/dev/null | grep -F "bench" | awk '{print $1}'; } | while read -r pid; do
    taskkill //F //PID "$pid" 2>/dev/null
  done
  sleep 1
}
run_one() {  # $1=特性声明 → stdout: ms（失败输出 DNF）
  local features="$1"
  echo "[dbg] kill 残留..." >&2
  # jps 在残留 JVM 句柄异常时会挂死且看门狗杀不掉管道孙进程——改用 wmic（实测不挂）
  for pid in $(wmic process where "name='java.exe'" get processid,commandline 2>/dev/null | grep -a "bench" | grep -ao '[0-9]* *$' | tr -d ' '); do
    echo "[dbg] kill 残留 JVM: $pid" >&2
    taskkill //F //PID "$pid" 2>/dev/null
  done
  rm -rf "$DOMDIR/$DOMAIN/osgi-cache"
  echo "[dbg] 写声明..." >&2
  grep -v "^payara\.feature\." "$OP" > "$OP.tmp"
  echo "$features" | tr ',' '\n' | sed 's/^ */payara.feature./; s/$/=true/' >> "$OP.tmp"
  mv "$OP.tmp" "$OP"
  local t0=$(now_ms)
  # 注意: 后台进程必须重定向到文件——若继承 run_one 的 stdout 管道写端,
  # 调用方 MS=$(run_one) 的命令替换会因管道不 EOF 而永久阻塞（经典 bash 坑）
  echo "[dbg] 启动域..." >&2
  ( sh "$GF" --interactive=false start-domain --domaindir "$DOMDIR" "$DOMAIN" > /tmp/slim-boot-$$.log 2>&1 ) &
  local end=$(( t0 + 150000 ))
  while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:8080/" 2>/dev/null; do
    [ "$(now_ms)" -gt "$end" ] && { echo "DNF"; stop_dom; return; }
    sleep 0.05
  done
  echo "[dbg] 8080 就绪, 记时停域..." >&2
  echo $(( $(now_ms) - t0 ))
  stop_dom
}
bundle_count() {  # 本轮 cache 的 bundle 数（停机后数）
  ls "$DOMDIR/$DOMAIN/osgi-cache/felix" 2>/dev/null | grep -ac "bundle[0-9]"
}

A_VALS=(); B_VALS=(); A_BUNDLES=0; B_BUNDLES=0
echo "== web-slim vs web 交替测量（每侧 $ROUNDS 轮）=="
for i in $(seq 1 "$ROUNDS"); do
  echo "[t=$(date +%H:%M:%S)] R$i A 启动中..." >&2
  MS=$(run_one "web-slim,admin-rest"); A_BUNDLES=$(bundle_count)
  echo "R$i A(web-slim) [$A_BUNDLES bundles] ${MS}ms"; A_VALS+=("$MS")
  echo "[t=$(date +%H:%M:%S)] R$i B 启动中..." >&2
  MS=$(run_one "web,admin-rest"); B_BUNDLES=$(bundle_count)
  echo "R$i B(web)      [$B_BUNDLES bundles] ${MS}ms"; B_VALS+=("$MS")
done

median() { printf '%s\n' "$@" | grep -a '^[0-9]*$' | sort -n | awk '{a[NR]=$1} END{if(NR%2) print a[(NR+1)/2]; else print int((a[NR/2]+a[NR/2+1])/2)}'; }
A_MED=$(median "${A_VALS[@]}"); B_MED=$(median "${B_VALS[@]}")
echo "== 汇总 =="
echo "A(web-slim, $A_BUNDLES bundles): 各轮 ${A_VALS[*]} → 中位 ${A_MED}ms"
echo "B(web,      $B_BUNDLES bundles): 各轮 ${B_VALS[*]} → 中位 ${B_MED}ms"
echo "bundle 差: $((B_BUNDLES - A_BUNDLES))（A 比 B 少装）; 时序中位差: $((B_MED - A_MED))ms"
