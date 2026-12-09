#!/usr/bin/env bash
# web 容器特性化细化验证（PLAN.md 2026-12-08）:
#   用法: refine-web-verify.sh <features逗号分隔> <war名(不含路径,在 work/ 下)> <探测路径>
#   例:  refine-web-verify.sh web,admin-rest hello.war /hello/hello
#   例:  refine-web-verify.sh web,jsp,admin-rest jsp-test.war /jsp-test/index.jsp
# 流程: 写域声明 → 清 cache → 启动 → 部署 war → GET 探测 → 停域
set -euo pipefail
PROG="$(cd "$(dirname "$0")/.." && pwd)"
RUN="$PROG/runs/${RUN_LABEL:-m1-census}"
DOMAIN="bench"
FEATURES="${1:?用法: refine-web-verify.sh <features> <war名> <path>}"
WAR="$PROG/work/${2:?缺 war 名}"
PATH_="${3:?缺探测路径}"

die() { echo "refine: $*" >&2; exit 1; }
gf_bin() {
  if   [ -d "$RUN/install/glassfish/bin" ];      then echo "$RUN/install/glassfish/bin"
  elif [ -d "$RUN/install/payara7/glassfish/bin" ]; then echo "$RUN/install/payara7/glassfish/bin"
  else die "找不到 glassfish/bin"; fi
}
asadmin() { local run="$1"; shift; sh "$(gf_bin "$run")/asadmin" --interactive=false "$@"; }
DOMDIR="$(cygpath -m "$RUN/install/domains" 2>/dev/null || echo "$RUN/install/domains")"
OSGIPROPS="$DOMDIR/$DOMAIN/config/osgi.properties"
[ -f "$OSGIPROPS.bak" ] || cp "$OSGIPROPS" "$OSGIPROPS.bak"
[ -f "$WAR" ] || die "war 不存在: $WAR"

{ jps -m 2>/dev/null | grep -F "$DOMAIN" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null || true
done || true
rm -rf "$DOMDIR/$DOMAIN/osgi-cache"

echo "== 声明: $FEATURES =="
grep -v "^payara\.feature\." "$OSGIPROPS" > "$OSGIPROPS.tmp"
echo "$FEATURES" | tr ',' '\n' | sed 's/^ */payara.feature./; s/$/=true/' >> "$OSGIPROPS.tmp"
mv "$OSGIPROPS.tmp" "$OSGIPROPS"
# install 级 osgi.properties 也可能有残留声明（双通道合并是并集, 必须一并清）
INSTPROPS="$(gf_bin "$RUN")/../config/osgi.properties"
[ -f "$INSTPROPS" ] && grep -v "^payara\.feature\." "$INSTPROPS" > "$INSTPROPS.new" && mv "$INSTPROPS.new" "$INSTPROPS"
grep -c "^payara\.feature\." "$OSGIPROPS" | { read -r n; echo "  域级声明行: $n"; } || true

LOG="$DOMDIR/$DOMAIN/logs/server.log"
LOG_BEFORE=$(stat -c %s "$LOG" 2>/dev/null || echo 0)
( asadmin "$RUN" start-domain --domaindir "$DOMDIR" "$DOMAIN" > /tmp/refine-boot.log 2>&1 ) &
end=$(( $(date +%s%3N) + 180000 ))
while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:4848" 2>/dev/null; do
  [ "$(date +%s%3N)" -gt "$end" ] && die "4848 未就绪（声明=$FEATURES）"
  sleep 0.2
done
echo "== 启动 OK =="
APPNAME=$(basename "$WAR" | sed 's/\.[^.]*$//')
asadmin "$RUN" undeploy "$APPNAME" > /dev/null 2>&1 || true
asadmin "$RUN" deploy --force=true "$WAR" > /tmp/refine-deploy.out 2>&1 || true
sleep 3
BODY=$(curl -s --max-time 15 "http://127.0.0.1:8080$PATH_" || echo "(连接失败)")
echo "GET $PATH_ → $(echo "$BODY" | head -c 120)"
case "$BODY" in
  *-OK*) echo "== ✓ 探测通过 ==" ;;
  *)     echo "== !! 探测未过 — server.log 切片: =="
         tail -c +$((LOG_BEFORE + 1)) "$LOG" | grep -aA4 "SEVERE\|严重\|Exception while" | head -12 || true ;;
esac
asadmin "$RUN" stop-domain --host 127.0.0.1 --domaindir "$DOMDIR" "$DOMAIN" > /dev/null 2>&1 || true
{ jps -m 2>/dev/null | grep -F "$DOMAIN" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null || true
done || true
echo "== 完成 =="
