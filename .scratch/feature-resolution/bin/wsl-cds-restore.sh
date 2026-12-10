#!/usr/bin/env bash
# 恢复 domain.xml 干净状态（移除全部 CDS 实验参数行）
set -u
DX="/home/zlc/payara-slim-bench/install/domains/bench/config/domain.xml"
sed -i '\|-XX:ArchiveClassesAtExit|d; \|XX:SharedArchiveFile|d; /UnlockDiagnosticVMOptions/d; /AllowArchivingWithJavaAgent/d' "$DX"
echo "CDS 参数残留: $(grep -ac 'ArchiveClasses\|SharedArchive\|UnlockDiagnostic\|AllowArchiving' "$DX")"
rm -rf "/home/zlc/payara-slim-bench/install/payara7/glassfish/domains/bench/osgi-cache"
echo "== 恢复启动验证 =="
GF="/home/zlc/payara-slim-bench/install/payara7/glassfish/bin/asadmin"
( sh "$GF" --interactive=false start-domain bench > /dev/null 2>&1 ) &
end=$(( $(date +%s%3N) + 240000 ))
while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:4848" 2>/dev/null; do
  [ "$(date +%s%3N)" -gt "$end" ] && { echo "4848 未就绪"; exit 1; }
  sleep 0.2
done
echo "4848 就绪 ✓（域恢复正常）"
sh "$GF" --interactive=false stop-domain --host 127.0.0.1 bench > /dev/null 2>&1
sleep 3
jps -m 2>/dev/null | grep -a "ASMain" | awk '{print $1}' | while read -r pid; do
  kill -9 "$pid" 2>/dev/null
done
echo "== 完成 =="
