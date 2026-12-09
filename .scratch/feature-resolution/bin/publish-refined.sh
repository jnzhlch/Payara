#!/usr/bin/env bash
# 发布细化后的清单（web/jsp/websocket/jsf）到测试域 install 级 features/
set -u
W="$(cd "$(dirname "$0")/.." && pwd)"
FEAT="$W/verified-features"
DEST="$W/runs/m1-census/install/payara7/glassfish/config/features"
[ -d "$DEST" ] || { echo "目标目录不存在: $DEST"; exit 1; }
cp "$FEAT/web.properties" "$FEAT/jsp.properties" "$FEAT/websocket.properties" "$FEAT/jsf.properties" "$DEST/"
echo "已发布: web jsp websocket jsf → $DEST"
head -1 "$DEST/web.properties" "$DEST/jsp.properties"
