#!/usr/bin/env bash
# 折叠 manifest 续行后查 jakarta.websocket 根包导出
set -u
sed ':a;N;$!ba;s/\n //g' "D:/AIspace/Payara/.scratch/feature-resolution/work/wsapi-manifest.txt" \
  > "D:/AIspace/Payara/.scratch/feature-resolution/work/wsapi-folded.txt"
echo "== Export-Package 段（折叠后）=="
grep -ao 'Export-Package:.\{0,600\}' "D:/AIspace/Payara/.scratch/feature-resolution/work/wsapi-folded.txt" | head -c 600
echo
echo "== jakarta.websocket 根包导出 =="
grep -ao 'jakarta.websocket;version="[0-9.]*"' "D:/AIspace/Payara/.scratch/feature-resolution/work/wsapi-folded.txt" | head -2
