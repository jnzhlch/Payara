#!/usr/bin/env bash
# bug B 第二层 NPE 诊断（PLAN.md 2026-12-08）:
#   部署诊断版 nucleus-resources.jar（ResourceDeployer 未匹配时打印细节）
#   → 三特性域 → 部署 ejb-hello.war → 抓 getResourceDeployer 诊断日志
set -euo pipefail
PROG="$(cd "$(dirname "$0")/.." && pwd)"
RUN="$PROG/runs/${1:-m1-census}"
DOMAIN="bench"
DIAG_JAR="${DIAG_JAR:-D:/AIspace/Payara/nucleus/resources/target/nucleus-resources.jar}"
HELLO_WAR="$PROG/work/ejbonly/ejb-hello.war"

die() { echo "diag: $*" >&2; exit 1; }
gf_bin() {
  if   [ -d "$RUN/install/glassfish/bin" ];      then echo "$RUN/install/glassfish/bin"
  elif [ -d "$RUN/install/payara7/glassfish/bin" ]; then echo "$RUN/install/payara7/glassfish/bin"
  else die "找不到 glassfish/bin"; fi
}
asadmin() { local run="$1"; shift; sh "$(gf_bin "$run")/asadmin" --interactive=false "$@"; }
DOMDIR="$(cygpath -m "$RUN/install/domains" 2>/dev/null || echo "$RUN/install/domains")"
[ -f "$DIAG_JAR" ] || die "诊断 jar 不存在: $DIAG_JAR"

{ jps -m 2>/dev/null | grep -F "/domains/$DOMAIN" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null || true
done || true
rm -rf "$DOMDIR/$DOMAIN/osgi-cache"

echo "== 部署诊断版 nucleus-resources.jar =="
[ -f "$DOMDIR/nucleus-resources.jar.bak" ] || cp "$(gf_bin "$RUN")/../modules/nucleus-resources.jar" "$DOMDIR/nucleus-resources.jar.bak"
cp "$DIAG_JAR" "$(gf_bin "$RUN")/../modules/nucleus-resources.jar"

LOG="$DOMDIR/$DOMAIN/logs/server.log"
LOG_BEFORE=$(stat -c %s "$LOG" 2>/dev/null || echo 0)
echo "== 启动 =="
( asadmin "$RUN" start-domain --domaindir "$DOMDIR" "$DOMAIN" >/dev/null 2>&1 ) &
end=$(( $(date +%s%3N) + 180000 ))
while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:4848" 2>/dev/null; do
  [ "$(date +%s%3N)" -gt "$end" ] && die "4848 未就绪"
  sleep 0.2
done
echo "== 部署 ejb-hello.war =="
asadmin "$RUN" deploy --force=true "$HELLO_WAR" > /tmp/mes-deploy.out 2>&1 || true
sleep 3
curl -s --max-time 10 "http://127.0.0.1:8080/ejb-hello/hello" | head -c 120 || true
echo
echo "== 诊断日志（ResourceDeployer 未匹配）=="
tail -c +$((LOG_BEFORE + 1)) "$LOG" | grep -a "ResourceDeployer 未匹配" | head -3 || echo "（未见诊断日志）"
asadmin "$RUN" stop-domain --host 127.0.0.1 --domaindir "$DOMDIR" "$DOMAIN" > /dev/null 2>&1 || true
{ jps -m 2>/dev/null | grep -F "/domains/$DOMAIN" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null || true
done || true
echo "== 完成（备份: $DOMDIR/nucleus-resources.jar.bak）=="
