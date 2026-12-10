#!/usr/bin/env bash
# 读 classload.log 的分桶曲线与 vb-forensics 的关键行
set -u
CL="/home/zlc/payara-slim-bench/logs-wsl/classload.log"
grep -ao '\[[0-9]\.[0-9]\{3\}s\]' "$CL" | tr -d '[]s' > /tmp/cl-sec.txt
echo "== 0.5s 分桶（类数）=="
awk '{b=int($1/0.5); c[b]++} END{for(k=0; k<14; k++) printf "%5.1fs: %5d\n", k*0.5, (c[k]==""?0:c[k])}' /tmp/cl-sec.txt
echo ""
L="/home/zlc/payara-slim-bench/logs-wsl/vb-forensics.log"
echo "== vb-forensics 的启动关键行（97 行附近，FeatureResolver→注册→HK2）=="
sed -n '97,120p' "$L" | grep -av "^\s*$" | head -c 900
echo
