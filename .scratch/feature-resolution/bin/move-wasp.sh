#!/usr/bin/env bash
# 边界修正 v4: wasp(org.glassfish.jsp.api 桥)+connector 系归 web 核心（web-glue 硬依赖链）
set -u
F="$(cd "$(dirname "$0")/.." && pwd)/verified-features"
sed -i "s/war-util.jar,web-cli.jar/war-util.jar,wasp.jar,web-cli.jar/" "$F/web.properties"
sed -i "s/jaspic-servlet-utils.jar,realm-stores.jar/jaspic-servlet-utils.jar,jspcaching-connector.jar,jstl-connector.jar,realm-stores.jar/" "$F/web.properties"
sed -i "s#security 链暂留; web-glue 硬依赖 JSP API、web-core 硬依赖 tyrus-container-servlet(fail-fast 实证)#security 链暂留; 硬依赖链实证: web-glue→jsp-api+wasp(org.glassfish.jsp.api)+jstl/jspcaching connector, web-core→tyrus-container-servlet#" "$F/web.properties"
sed -i "s/feature.bundles=expressly.jar,jakarta.servlet.jsp.jstl-api.jar,jspcaching-connector.jar,jstl-connector.jar,wasp.jar/feature.bundles=expressly.jar,jakarta.servlet.jsp.jstl-api.jar/" "$F/jsp.properties"
sed -i 's#EL 实现(expressly)随本特性; JSP API 在 web(web-glue 硬依赖, fail-fast 实证)#Jasper(wasp)与 connector 系为 web-glue 硬依赖归 web; 本特性=EL 实现+JSTL API(可裁部分)#' "$F/jsp.properties"
echo "web: $(grep -o '[a-z0-9.-]*\.jar' "$F/web.properties" | wc -l)  jsp: $(grep -o '[a-z0-9.-]*\.jar' "$F/jsp.properties" | wc -l)"
