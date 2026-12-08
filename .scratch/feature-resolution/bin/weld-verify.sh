#!/usr/bin/env bash
# weld lookup 修复闭环验证（PLAN.md bug B 2026-12-08）:
#   部署补丁 weld-integration.jar → 三特性域 → 部署 ejb-hello.war → 期望 EJB-OK
# 用法: weld-verify.sh [run_label]
set -euo pipefail
PROG="$(cd "$(dirname "$0")/.." && pwd)"
RUN="$PROG/runs/${1:-m1-census}"
DOMAIN="bench"
WELD_JAR="${WELD_JAR:-D:/AIspace/Payara/appserver/web/weld-integration/target/weld-integration.jar}"
HELLO_WAR="$PROG/work/ejbonly/ejb-hello.war"

die() { echo "weld-verify: $*" >&2; exit 1; }
gf_bin() {
  if   [ -d "$RUN/install/glassfish/bin" ];      then echo "$RUN/install/glassfish/bin"
  elif [ -d "$RUN/install/payara7/glassfish/bin" ]; then echo "$RUN/install/payara7/glassfish/bin"
  else die "找不到 glassfish/bin"; fi
}
asadmin() { local run="$1"; shift; sh "$(gf_bin "$run")/asadmin" --interactive=false "$@"; }
DOMDIR="$(cygpath -m "$RUN/install/domains" 2>/dev/null || echo "$RUN/install/domains")"
[ -f "$WELD_JAR" ] || die "weld-integration 构建产物不存在: $WELD_JAR"

{ jps -m 2>/dev/null | grep -F "/domains/$DOMAIN" | awk '{print $1}'; } | while read -r pid; do
  echo "kill 残留: $pid"; taskkill //F //PID "$pid" 2>/dev/null || true
done || true
rm -rf "$DOMDIR/$DOMAIN/osgi-cache"

echo "== 部署补丁 weld-integration.jar =="
[ -f "$DOMDIR/weld-integration.jar.bak" ] || cp "$(gf_bin "$RUN")/../modules/weld-integration.jar" "$DOMDIR/weld-integration.jar.bak"
cp "$WELD_JAR" "$(gf_bin "$RUN")/../modules/weld-integration.jar"

LOG="$DOMDIR/$DOMAIN/logs/server.log"
LOG_BEFORE=$(stat -c %s "$LOG" 2>/dev/null || echo 0)
echo "== 启动三特性域 =="
( asadmin "$RUN" start-domain --domaindir "$DOMDIR" "$DOMAIN" >/dev/null 2>&1 ) &
end=$(( $(date +%s%3N) + 180000 ))
while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:4848" 2>/dev/null; do
  [ "$(date +%s%3N)" -gt "$end" ] && die "4848 未就绪"
  sleep 0.2
done
echo "== 部署 ejb-hello.war =="
asadmin "$RUN" deploy --force=true "$HELLO_WAR" > /tmp/weld-deploy.out 2>&1 || true
sleep 3
BODY=$(curl -s --max-time 15 "http://127.0.0.1:8080/ejb-hello/hello" || echo "(连接失败)")
echo "GET /ejb-hello/hello → $(echo "$BODY" | head -c 200)"
case "$BODY" in
  EJB-OK*) echo "== ✓✓ 闭环成功: weld lookup 修复生效, EJB 部署链路修复 ==" ;;
  *)       echo "== 仍失败 — 查 /tmp/weld-deploy.out 与日志切片 =="
           tail -c +$((LOG_BEFORE + 1)) "$LOG" > /tmp/weld-slice.log 2>/dev/null || true
           grep -aA4 "WeldDeployer load method" /tmp/weld-slice.log | head -8 || true ;;
esac
asadmin "$RUN" stop-domain --host 127.0.0.1 --domaindir "$DOMDIR" "$DOMAIN" > /dev/null 2>&1 || true
{ jps -m 2>/dev/null | grep -F "/domains/$DOMAIN" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null || true
done || true
echo "== 完成（补丁备份: $DOMDIR/weld-integration.jar.bak）=="
