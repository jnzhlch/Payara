#!/usr/bin/env bash
# jvm-options 的一次性清理+注入（awk 精确行过滤, 避免 sed 链互踩）
set -u
DX="/home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml"
JFR="/home/zlc/payara-slim-bench/logs-wsl/boot.jfr"
JFRLINE='    <jvm-options>-XX:StartFlightRecording=dumponexit=true,filename='"$JFR"',maxsize=200m</jvm-options>'
awk -v jfrline="$JFRLINE" '
  /-XX:\+UnlockDiagnosticVMOptions/ {next}
  /-XX:ArchiveClassesAtExit/ {next}
  /-XX:SharedArchiveFile/ {next}
  /-XX:\+AllowArchivingWithJavaAgent/ {next}
  /-XX:StartFlightRecording/ {next}
  /<jvm-options>-client<\/jvm-options>/ {
    print
    print jfrline
    next
  }
  {print}
' "$DX" > "$DX.new" && mv "$DX.new" "$DX"
echo "== 清理+注入后 =="
echo "StartFlightRecording 行: $(grep -ac StartFlightRecording "$DX")"
echo "残留 CDS 行: $(grep -ac 'UnlockDiagnostic\|ArchiveClasses\|SharedArchive\|AllowArchiving' "$DX")"
