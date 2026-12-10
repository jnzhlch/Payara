#!/usr/bin/env bash
# CDS 绕行实验: AllowArchivingWithJavaAgent 训练 → 使用 → 对比 total
set -u
RUN="/home/zlc/payara-slim-bench/install"
GF="$RUN/payara7/glassfish/bin/asadmin"
DOMDIR="$RUN/payara7/glassfish/domains"
DX="$DOMDIR/bench/config/domain.xml"
JSA="/home/zlc/payara-slim-bench/web-slim.jsa"
LOG="$DOMDIR/bench/logs/server.log"

cds_clean() {  # 清所有 CDS 参数行
  sed -i '\|-XX:ArchiveClassesAtExit|d; \|XX:SharedArchiveFile|d; /UnlockDiagnosticVMOptions/d' "$DX"
}
jvm_train_add() {
  grep -aq "ArchiveClassesAtExit" "$DX" && return 0
  sed -i "s|<jvm-options>-client</jvm-options>|<jvm-options>-client</jvm-options>\n    <jvm-options>-XX:+UnlockDiagnosticVMOptions</jvm-options>\n    <jvm-options>-XX:+AllowArchivingWithJavaAgent</jvm-options>\n    <jvm-options>-XX:ArchiveClassesAtExit=$JSA</jvm-options>|" "$DX"
}
jvm_use_add() {
  grep -aq "SharedArchiveFile" "$DX" && return 0
  sed -i "s|<jvm-options>-client</jvm-options>|<jvm-options>-client</jvm-options>\n    <jvm-options>-XX:SharedArchiveFile=$JSA</jvm-options>|" "$DX"
}
boot_total() {
  rm -rf "$DOMDIR/bench/osgi-cache"
  ( sh "$GF" --interactive=false start-domain bench > /dev/null 2>&1 ) &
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

echo "== 清残留 CDS 参数 =="
kill_all
cds_clean
grep -ac "ArchiveClasses\|SharedArchive\|UnlockDiagnostic" "$DX" | { read -r n; echo "  CDS 参数行: $n"; }

echo "== 训练（AllowArchivingWithJavaAgent）=="
rm -f "$JSA"
jvm_train_add
( sh "$GF" --interactive=false start-domain bench > /home/zlc/payara-slim-bench/logs-wsl/cds-train2.log 2>&1 ) &
end=$(( $(date +%s%3N) + 240000 ))
while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:8080/" 2>/dev/null; do
  [ "$(date +%s%3N)" -gt "$end" ] && break
  sleep 0.2
done
sleep 3
sh "$GF" --interactive=false stop-domain --host 127.0.0.1 bench > /dev/null 2>&1
sleep 4
ls -la "$JSA" 2>/dev/null | awk '{print "  归档生成: " $5 " 字节"}' || { echo "  !! 归档仍未生成"; grep -ai "cds\|archive\|agent" /home/zlc/payara-slim-bench/logs-wsl/cds-train2.log 2>/dev/null | head -2 | head -c 300; }
grep -a "特性解析" /home/zlc/payara-slim-bench/logs-wsl/cds-train2.log 2>/dev/null | head -1 | head -c 250

if [ -f "$JSA" ]; then
  echo "== 使用归档 ×2 =="
  cds_clean
  jvm_use_add
  C1=$(boot_total); C2=$(boot_total)
  echo "  CDS total: $C1 / $C2（对照基线 2636）"
  echo "== 清理 =="
  cds_clean
  grep -ac "SharedArchive" "$DX" | { read -r n; echo "  残留 CDS 行: $n"; }
fi
echo "== 完成 =="
