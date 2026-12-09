#!/usr/bin/env bash
# 边界修正 v6: jakarta.websocket-api 归 web 核心（tyrus-container-servlet 硬依赖, resolver 五层链实证）
set -u
F="D:/AIspace/Payara/.scratch/feature-resolution/verified-features/web.properties"
sed -i "s/jakarta.servlet.jsp-api.jar,jaspic-servlet-utils.jar/jakarta.servlet.jsp-api.jar,jakarta.websocket-api.jar,jaspic-servlet-utils.jar/" "$F"
sed -i "s/jakarta.websocket-api.jar,jakarta.websocket-client-api.jar,tyrus-client.jar/jakarta.websocket-client-api.jar,tyrus-client.jar/" "D:/AIspace/Payara/.scratch/feature-resolution/verified-features/websocket.properties"
echo "web: $(grep -o 'feature.bundles=.*' "$F" | tr ',' '\n' | grep -ac jar)  websocket: $(grep -o 'feature.bundles=.*' "D:/AIspace/Payara/.scratch/feature-resolution/verified-features/websocket.properties" | tr ',' '\n' | grep -ac jar)"
cp "$F" "D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install/payara7/glassfish/config/features/web.properties"
cp "D:/AIspace/Payara/.scratch/feature-resolution/verified-features/websocket.properties" "D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install/payara7/glassfish/config/features/websocket.properties"
echo "已同步 install 级"
