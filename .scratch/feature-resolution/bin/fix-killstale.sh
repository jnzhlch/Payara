#!/usr/bin/env bash
# 修正 refine-web-verify.sh 的 kill_stale 匹配（jps 输出为反斜杠路径, 原正斜杠 grep 匹配失效）
set -u
S="D:/AIspace/Payara/.scratch/feature-resolution/bin/refine-web-verify.sh"
sed -i 's|grep -F "/domains/\$DOMAIN"|grep -F "$DOMAIN"|g' "$S"
echo "残留旧匹配: $(grep -ac 'domains/\$DOMAIN' "$S")  新匹配: $(grep -ac 'grep -F "\$DOMAIN"' "$S")"
