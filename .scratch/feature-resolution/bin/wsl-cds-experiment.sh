#!/usr/bin/env bash
# AppCDS 实验（web-slim 域, WSL）:
#   步骤0: 基线 total（不加 CDS）
#   步骤1: 训练启动（-XX:ArchiveClassesAtExit=/home/zlc/web-slim.jsa）, 验证归档生成
#   步骤2: 使用归档（-XX:SharedArchiveFile）启动 ×2, 抓 total 对比
#   实现方式: domain.xml 的 jvm-options 临时注入/移除
set -u
RUN="/home/zlc/payara-slim-bench/install"
GF="$RUN/payara7/glassfish/bin/asadmin"
DOMDIR="$RUN/payara7/glassfish/domains"
DX="$DOMDIR/bench/config/domain.xml"
JSA="/home/zlc/payara-slim-bench/web-slim.jsa"
LOG="$DOMDIR/bench/logs/server.log"

jvm_add() {  # jvm-options 注入（两参数时 UnlockDiagnostic 必须在 diagnostic 参数之前）
  grep -aq "$2" "$DX" && return 0
  if [ -n "${1:-}" ]; then
    sed -i "s|<jvm-options>-Djavax.xml.accessExternalSchema=all</jvm-options>|<jvm-options>$1</jvm-options>\n    <jvm-options>$2</jvm-options>|" "$DX"
  else
    sed -i "s|<jvm-options>-Djavax.xml.accessExternalSchema=all</jvm-options>|<jvm-options>-Djavax.xml.accessExternalSchema=all</jvm-options>\n    <jvm-options>$2</jvm-options>|" "$DX"
  fi
}
jvm_del() {
  sed -i "\|$1|d" "$DX"
}
boot_total() {  # 启动+就绪, 输出最近一轮 total(ms)
  rm -rf "$DOMDIR/bench/osgi-cache"
  ( sh "$GF" --interactive=false start-domain bench > /tmp/cds-boot.log 2>&1 ) &
  end=$(( $(date +%s%3N) + 240000 ))
  while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:8080/" 2>/dev/null; do
    [ "$(date +%s%3N)" -gt "$end" ] && break
    sleep 0.05
  done
  sleep 3
  T=$(grep -a "startup services(" "$LOG" | tail -1 | grep -ao "total([0-9]*ms)" | grep -ao "[0-9]*")
  sh "$GF" --interactive=false stop-domain --host 127.0.0.1 bench > /dev/null 2>&1
  sleep 4
  echo "${T:-DNF}"
}
kill_all() { { jps -m 2>/dev/null | grep -a "ASMain" | awk '{print $1}'; } | while read -r pid; do kill -9 "$pid" 2>/dev/null; done; }

echo "== 步骤0: 基线（无 CDS）×2 =="
kill_all
B1=$(boot_total); B2=$(boot_total)
echo "  基线 total: $B1 / $B2"

echo "== 步骤1: 训练启动（生成归档）=="
kill_all
jvm_add "-XX:+UnlockDiagnosticVMOptions" "-XX:ArchiveClassesAtExit=$JSA"
rm -f "$JSA"
( sh "$GF" --interactive=false start-domain bench > /home/zlc/payara-slim-bench/logs-wsl/cds-train.log 2>&1 ) &
end=$(( $(date +%s%3N) + 240000 ))
while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:8080/" 2>/dev/null; do
  [ "$(date +%s%3N)" -gt "$end" ] && break
  sleep 0.2
done
sleep 2
sh "$GF" --interactive=false stop-domain --host 127.0.0.1 bench > /dev/null 2>&1
sleep 4
ls -la "$JSA" 2>/dev/null | awk '{print "  归档大小: " $5 " 字节"}' || echo "  !! 归档未生成（AppCDS 不支持此加载器结构?）"
grep -ac "CDS\|shared archive\|ArchiveClassesAtExit" /home/zlc/payara-slim-bench/logs-wsl/cds-train.log 2>/dev/null | { read -r n; echo "  训练日志相关行: $n"; } || true

if [ -f "$JSA" ]; then
  echo "== 步骤2: 使用归档启动 ×2 =="
  jvm_del "-XX:ArchiveClassesAtExit="
  jvm_add "-XX:SharedArchiveFile=$JSA"
  C1=$(boot_total); C2=$(boot_total)
  echo "  CDS total: $C1 / $C2"
  echo "== 清理 CDS 参数 =="
  jvm_del "-XX:SharedArchiveFile="
else
  echo "== 清理训练参数 =="
  jvm_del "-XX:ArchiveClassesAtExit="
fi
echo "== 实验：基线 $B1/$B2 vs CDS $C1/$C2 =="
