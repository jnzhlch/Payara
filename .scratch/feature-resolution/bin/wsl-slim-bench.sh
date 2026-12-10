#!/usr/bin/env bash
# WSL 交替测量: A=web-slim,admin-rest(181) vs B=web,admin-rest(约238) 各 N 轮
# 口径: 启动命令 → 8080 首响应墙钟(ms); 每轮清 cache + 清 featureManager 残留
set -u
RUN="/home/zlc/payara-slim-bench/install"
GF="$RUN/payara7/glassfish/bin/asadmin"
DOMDIR="$RUN/payara7/glassfish/domains"
ROUNDS="${1:-5}"
now_ms() { date +%s%3N; }
stop_dom() {
  sh "$GF" --interactive=false stop-domain --host 127.0.0.1 bench > /tmp/wsl-sb-stop.log 2>&1 &
  sleep 8
  jps -m 2>/dev/null | grep -a "ASMain" | awk '{print $1}' | while read -r pid; do
    kill -9 "$pid" 2>/dev/null
  done
  sleep 1
}
run_one() {  # $1=特性声明 → stdout: ms
  local features="$1"
  jps -m 2>/dev/null | grep -a "ASMain" | awk '{print $1}' | while read -r pid; do
    kill -9 "$pid" 2>/dev/null
  done
  rm -rf "$DOMDIR/bench/osgi-cache"
  DX="$DOMDIR/bench/config/domain.xml"
  sed -i '/<feature-manager/d' "$DX"
  OP="$DOMDIR/bench/config/osgi.properties"
  grep -v "^payara\.feature\." "$OP" > "$OP.tmp"
  echo "$features" | tr ',' '\n' | sed 's/^ */payara.feature./; s/$/=true/' >> "$OP.tmp"
  mv "$OP.tmp" "$OP"
  local t0=$(now_ms)
  ( sh "$GF" --interactive=false start-domain --domaindir "$DOMDIR" bench > /tmp/wsl-sb-boot.log 2>&1 ) &
  local end=$(( t0 + 240000 ))
  while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:8080/" 2>/dev/null; do
    [ "$(now_ms)" -gt "$end" ] && { echo "DNF"; stop_dom; return; }
    sleep 0.05
  done
  echo $(( $(now_ms) - t0 ))
  stop_dom
}
bundle_count() { ls "$DOMDIR/bench/osgi-cache/felix" 2>/dev/null | grep -ac "bundle[0-9]"; }

A_VALS=(); B_VALS=(); A_B=0; B_B=0
echo "== WSL 交替测量（每侧 $ROUNDS 轮）=="
for i in $(seq 1 "$ROUNDS"); do
  MS=$(run_one "web-slim,admin-rest"); A_B=$(bundle_count)
  echo "R$i A(web-slim) [$A_B bundles] ${MS}ms"; A_VALS+=("$MS")
  MS=$(run_one "web,admin-rest"); B_B=$(bundle_count)
  echo "R$i B(web)      [$B_B bundles] ${MS}ms"; B_VALS+=("$MS")
done
median() { printf '%s\n' "$@" | grep -a '^[0-9]*$' | sort -n | awk '{a[NR]=$1} END{if(NR%2) print a[(NR+1)/2]; else print int((a[NR/2]+a[NR/2+1])/2)}'; }
A_MED=$(median "${A_VALS[@]}"); B_MED=$(median "${B_VALS[@]}")
echo "== 汇总 =="
echo "A(web-slim, $A_B bundles): ${A_VALS[*]} → 中位 ${A_MED}ms"
echo "B(web,      $B_B bundles): ${B_VALS[*]} → 中位 ${B_MED}ms"
echo "bundle 差: $((B_B - A_B)); 时序中位差: $((B_MED - A_MED))ms"
