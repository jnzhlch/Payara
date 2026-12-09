#!/usr/bin/env bash
# 核对 web.properties bundles（重复项/总数）
set -u
F="D:/AIspace/Payara/.scratch/feature-resolution/verified-features/web.properties"
grep -o 'feature.bundles=.*' "$F" | tr ',' '\n' | sed 's/feature.bundles=//' | grep -a jar | sort | uniq -c | sort -rn | head -6
echo "总数: $(grep -o 'feature.bundles=.*' "$F" | tr ',' '\n' | grep -ac jar)"
