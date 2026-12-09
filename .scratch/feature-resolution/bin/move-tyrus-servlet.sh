#!/usr/bin/env bash
# 边界修正 v3: tyrus-container-servlet 归 web 核心（web-core 硬依赖 org.glassfish.tyrus.servlet）
set -u
F="$(cd "$(dirname "$0")/.." && pwd)/verified-features"
sed -i "s/war-util.jar,web-cli.jar/war-util.jar,tyrus-container-servlet.jar,web-cli.jar/" "$F/web.properties"
sed -i "s/tyrus-container-grizzly-client.jar,tyrus-container-servlet.jar,tyrus-core.jar/tyrus-container-grizzly-client.jar,tyrus-core.jar/" "$F/websocket.properties"
sed -i 's#security 链暂留; JSP API 是 web-glue 硬依赖(fail-fast 实证)归 web 核心, 实现(wasp/EL)归 jsp#security 链暂留; web-glue 硬依赖 JSP API、web-core 硬依赖 tyrus-container-servlet(fail-fast 实证)#' "$F/web.properties"
echo "web: $(grep -o '[a-z0-9.-]*\.jar' "$F/web.properties" | wc -l)  websocket: $(grep -o '[a-z0-9.-]*\.jar' "$F/websocket.properties" | wc -l)"
grep -ac "tyrus-container-servlet" "$F/web.properties" "$F/websocket.properties"
