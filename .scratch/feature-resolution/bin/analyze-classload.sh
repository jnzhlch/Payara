#!/usr/bin/env bash
# 类加载日志精细分析: 0.1s 分桶速率曲线 / gap 检测 / 包名分布
set -u
CL="/home/zlc/payara-slim-bench/logs-wsl/classload.log"
[ -f "$CL" ] || { echo "classload.log 不存在"; exit 1; }

# -Xlog:class+load 行格式: [0.123s][info][class,load] ... source: jrt:/...
# 提取 uptime 秒（毫秒精度）与类名
grep -ao '\[[0-9]\.[0-9]\{3\}s\]' "$CL" | tr -d '[]s' > /tmp/cl-sec.txt
grep -ao 'source: .*' "$CL" > /tmp/cl-src.txt
TOTAL=$(wc -l < /tmp/cl-sec.txt)
LAST=$(tail -1 /tmp/cl-sec.txt)
echo "== 总数: $TOTAL 类, 最后加载于 uptime ${LAST}s =="

echo ""
echo "== 0.5s 分桶速率曲线（类数/0.5s）=="
awk '{b=int($1/0.5); c[b]++} END{for(k=0; k<=int(${"'"$LAST"'"}"*2)+1; k++) printf "%4.1fs: %s\n", k*0.5, (c[k]==""?0:c[k])}' /tmp/cl-sec.txt 2>/dev/null | head -16

echo ""
echo "== gap 检测（相邻类加载间隔 >0.3s 的时段）=="
awk 'NR>1{d=($1-prev); if(d>0.3) printf "  gap: %.2fs → %.2fs (%.2fs 空窗)\n", prev, $1, d} {prev=$1}' /tmp/cl-sec.txt | head -8

echo ""
echo "== 类来源包名 TOP12 =="
grep -ao '^\[ *[0-9.]*s\]\[[a-z,]*\]\[[a-z]*\] [a-z.$]*' /tmp/cl-src.txt 2>/dev/null | head -2
# 从 classload.log 原文直接提取类名（[time][level][tag] 类名 source: ...）
grep -ao '\] [a-z][a-zA-Z0-9_.$]* source:' "$CL" | sed 's/\] //; s/ source://' | awk -F. '{if (NF>=4) print $1"."$2"."$3; else if (NF>=2) print $1"."$2; else print $1}' | sort | uniq -c | sort -rn | head -12
