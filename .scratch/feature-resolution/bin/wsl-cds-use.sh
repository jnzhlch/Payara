#!/usr/bin/env bash
# CDS 使用对比: 清 Archive/Unlock 参数 → 加 SharedArchiveFile → boot ×2 抓 total（对照基线 2636）
set -u
RUN="/home/zlc/payara-slim-bench/install"
GF="$RUN/payara7/glassfish/bin/asadmin"
DOMDIR="$RUN/payara7/glassfish/domains"
DX="$DOMDIR/bench/config/domain.xml"
JSA="/home/zlc/payara-slim-bench/web-slim.jsa"
LOG="$DOMDIR/bench/logs/server.log"

echo "== 参数切换 =="
sed -i '\|-XX:ArchiveClassesAtExit|d; /UnlockDiagnosticVMOptions/d; /AllowArchivingWithJavaAgent/d' "$DX"
grep -aq "SharedArchiveFile" "$DX" || sed -i "s|<jvm-options>-client</jvm-options>|<jvm-options>-client</jvm-options>\n    <jvm-options>-XX:SharedArchiveFile=$JSA</jvm-options>|" "$DX"
echo "  SharedArchiveFile 行: $(grep -ac 'SharedArchiveFile' "$DX")"

kill_all() { jps -m 2>/dev/null | grep -a "ASMain" | awk '{print $1}' | while read -r pid; do kill -9 "$pid" 2>/dev/null; done; }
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

echo "== CDS 启动 ×2 =="
kill_all
C1=$(boot_total); C2=$(boot_total)
echo "  CDS total: $C1 / $C2（对照基线 2636/2636）"

echo "== 恢复干净参数 =="
cds_clean() {
  sed -i '\|-XX:ArchiveClassesAtExit|d; \|XX:SharedArchiveFile|d; /UnlockDiagnosticVMOptions/d; /AllowArchivingWithJavaAgent/d' "$DX"
}
cds_clean
echo "  残留: $(grep -ac 'SharedArchive\|ArchiveClasses\|UnlockDiagnostic' "$DX")"
echo "== 完成 =="
