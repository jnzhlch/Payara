#!/usr/bin/env bash
# 边界修正 v2: jakarta.servlet.jsp-api 归 web 核心（web-glue 硬依赖, fail-fast 实证）
set -u
F="$(cd "$(dirname "$0")/.." && pwd)/verified-features"
sed -i "s/jaspic-servlet-utils.jar,realm-stores.jar/jakarta.servlet.jsp-api.jar,jaspic-servlet-utils.jar,realm-stores.jar/" "$F/web.properties"
sed -i "s/expressly.jar,jakarta.servlet.jsp.jstl-api.jar/expressly.jar,jakarta.servlet.jsp.jstl-api.jar/" "$F/jsp.properties"
sed -i 's#security 链(9 jar: soteria 系/websecurity/realm-stores/jaspic/epicyro)暂留本特性, 第二批独立化#security 链暂留; JSP API 是 web-glue 硬依赖(fail-fast 实证)归 web 核心, 实现(wasp/EL)归 jsp#' "$F/web.properties"
sed -i 's#EL 实现(expressly)随本特性, EL API 在 web#EL 实现(expressly)随本特性; JSP API 在 web(web-glue 硬依赖)#' "$F/jsp.properties"
echo "web jars: $(grep -o '[a-z0-9.-]*\.jar' "$F/web.properties" | wc -l)"
echo "jsp jars: $(grep -o '[a-z0-9.-]*\.jar' "$F/jsp.properties" | wc -l)"
grep -c "jsp-api" "$F/web.properties" "$F/jsp.properties"
