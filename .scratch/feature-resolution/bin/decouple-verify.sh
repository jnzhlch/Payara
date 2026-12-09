#!/usr/bin/env bash
# 解耦闭环验证（PLAN.md web 容器细化 2026-12-09）:
#   1. 部署解耦补丁（web-core.jar + web-glue.jar）
#   2. 域级放 web-slim 清单（覆盖 install 级 37-jar 版）+ 声明 web-slim,admin-rest
#   3. 启动 → 部署 hello.war → 期望 hello-feature-web（无 jsp/wasp/tyrus jar 状态下）
# 用法: decouple-verify.sh [run_label]
set -euo pipefail
PROG="D:/AIspace/Payara/.scratch/feature-resolution"
RUN="$PROG/runs/${1:-m1-census}"
DOMAIN="bench"
WC_JAR="${WC_JAR:-D:/AIspace/Payara/appserver/web/web-core/target/web-core.jar}"
WG_JAR="${WG_JAR:-D:/AIspace/Payara/appserver/web/web-glue/target/web-glue.jar}"
HELLO_WAR="$PROG/work/hello2.war"

die() { echo "decouple: $*" >&2; exit 1; }
gf_bin() {
  if   [ -d "$RUN/install/glassfish/bin" ];      then echo "$RUN/install/glassfish/bin"
  elif [ -d "$RUN/install/payara7/glassfish/bin" ]; then echo "$RUN/install/payara7/glassfish/bin"
  else die "找不到 glassfish/bin"; fi
}
asadmin() { local run="$1"; shift; sh "$(gf_bin "$run")/asadmin" --interactive=false "$@"; }
DOMDIR="$(cygpath -m "$RUN/install/domains" 2>/dev/null || echo "$RUN/install/domains")"
MODULES="$(gf_bin "$RUN")/../modules"
FEAT="$DOMDIR/$DOMAIN/config/features"
[ -f "$WC_JAR" ] && [ -f "$WG_JAR" ] || die "补丁 jar 缺失（先构建 web-core/web-glue）"

{ jps -m 2>/dev/null | grep -F "bench" | awk '{print $1}'; } | while read -r pid; do
  echo "kill 残留: $pid"; taskkill //F //PID "$pid" 2>/dev/null || true
done || true
rm -rf "$DOMDIR/$DOMAIN/osgi-cache"

echo "== 部署解耦补丁 =="
[ -f "$MODULES/web-core.jar.orig" ] || cp "$MODULES/web-core.jar" "$MODULES/web-core.jar.orig"
[ -f "$MODULES/web-glue.jar.orig" ] || cp "$MODULES/web-glue.jar" "$MODULES/web-glue.jar.orig"
cp "$WC_JAR" "$MODULES/web-core.jar"
cp "$WG_JAR" "$MODULES/web-glue.jar"

echo "== 域级 web-slim 清单（覆盖 install 级 37-jar 版）=="
cp "$PROG/verified-features/web-slim.properties" "$FEAT/web-slim.properties"

echo "== 声明 web-slim,admin-rest =="
OP="$DOMDIR/$DOMAIN/config/osgi.properties"
[ -f "$OP.bak" ] || cp "$OP" "$OP.bak"
grep -v "^payara\.feature\." "$OP" > "$OP.tmp"
printf 'payara.feature.web-slim=true\npayara.feature.admin-rest=true\n' >> "$OP.tmp"
mv "$OP.tmp" "$OP"
# install 级 osgi.properties 残留声明一并清
IP="$(gf_bin "$RUN")/../config/osgi.properties"
[ -f "$IP" ] && grep -v "^payara\.feature\." "$IP" > "$IP.new" && mv "$IP.new" "$IP"

LOG="$DOMDIR/$DOMAIN/logs/server.log"
LOG_BEFORE=$(stat -c %s "$LOG" 2>/dev/null || echo 0)
echo "== 启动 =="
( asadmin "$RUN" start-domain --domaindir "$DOMDIR" "$DOMAIN" > /tmp/decouple-boot.log 2>&1 ) &
end=$(( $(date +%s%3N) + 180000 ))
while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:4848" 2>/dev/null; do
  [ "$(date +%s%3N)" -gt "$end" ] && die "4848 未就绪（web-slim 解耦后启动失败?）"
  sleep 0.2
done
echo "  4848 就绪"
tail -c +$((LOG_BEFORE + 1)) "$LOG" | grep -a "Unable to resolve" | head -1 | head -c 300 || echo "  （无 OSGi 解析错误）"
# 等启动期自动加载（RunLevel 线程）完成——否则 deploy 撞 already-loaded 竞态
sleep 10
asadmin "$RUN" list-applications > /dev/null 2>&1 || true

echo "== 部署 hello.war =="
asadmin "$RUN" undeploy hello2 > /dev/null 2>&1 || true
asadmin "$RUN" deploy --force=true "$HELLO_WAR" > /tmp/decouple-deploy.out 2>&1 || true
sleep 5
BODY=$(curl -s --max-time 15 "http://127.0.0.1:8080/hello2/hello" || echo "(连接失败)")
echo "GET /hello2/hello → $(echo "$BODY" | head -c 120)"
case "$BODY" in
  hello-feature-web*) echo "== ✓✓ 解耦成功: 无 JSP/WS 实现的纯 servlet 核心域部署通过 ==" ;;
  *)                   echo "== 仍失败 — 见 /tmp/decouple-deploy.out 与 /tmp/decouple-boot.log ==" ;;
esac
asadmin "$RUN" stop-domain --host 127.0.0.1 --domaindir "$DOMDIR" "$DOMAIN" > /dev/null 2>&1 || true
{ jps -m 2>/dev/null | grep -F "bench" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null || true
done || true
echo "== 完成（补丁备份: web-core.jar.orig / web-glue.jar.orig）=="
