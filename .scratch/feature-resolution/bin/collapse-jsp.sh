#!/usr/bin/env bash
# 边界修正 v5（fail-fast 结论）: GlassFish 架构里 JSP 与容器桥接深度耦合
# (web-glue→jsp-api, web-glue→wasp(org.glassfish.jsp.api), wasp→jstl-api 全硬依赖)
# → jsp 特性取消, wasp/jstl-api/expressly 全回 web; 细化产出落在 websocket/jsf 分离
set -u
F="D:/AIspace/Payara/.scratch/feature-resolution/verified-features"
sed -i "s/jaspic-servlet-utils.jar,realm-stores.jar/jakarta.servlet.jsp.jstl-api.jar,jaspic-servlet-utils.jar,jspcaching-connector.jar,jstl-connector.jar,realm-stores.jar/" "$F/web.properties"
sed -i "s/war-util.jar,wasp.jar,web-cli.jar/expressly.jar,war-util.jar,wasp.jar,web-cli.jar/" "$F/web.properties"
sed -i 's#security 链暂留; 硬依赖链实证: web-glue→jsp-api+wasp(org.glassfish.jsp.api)+jstl/jspcaching connector, web-core→tyrus-container-servlet#security 链暂留; fail-fast 实证: JSP 与容器桥接深度耦合(web-glue→jsp-api/wasp/jstl-connector, wasp→jstl-api 全硬依赖), jsp 无可裁空间→jsp 特性取消(2026-12-09)#' "$F/web.properties"
rm -f "$F/jsp.properties"
echo "web jars: $(grep -o 'feature.bundles=.*' "$F/web.properties" | tr ',' '\n' | grep -ac jar)"
ls "$F/jsp.properties" 2>/dev/null || echo "jsp.properties 已删除"
