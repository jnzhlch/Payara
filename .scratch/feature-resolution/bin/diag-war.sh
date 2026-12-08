#!/usr/bin/env bash
# bug C 诊断 war 部署: dump 服务器内 JAXP 实现（PLAN.md 2026-12-08）
# 用法: diag-war.sh [run_label]
set -euo pipefail
PROG="$(cd "$(dirname "$0")/.." && pwd)"
RUN="$PROG/runs/${1:-m1-census}"
DOMAIN="bench"
WAR="$PROG/work/xml-diag.war"

die() { echo "diag: $*" >&2; exit 1; }
gf_bin() {
  if   [ -d "$RUN/install/glassfish/bin" ];      then echo "$RUN/install/glassfish/bin"
  elif [ -d "$RUN/install/payara7/glassfish/bin" ]; then echo "$RUN/install/payara7/glassfish/bin"
  else die "找不到 glassfish/bin"; fi
}
asadmin() { local run="$1"; shift; sh "$(gf_bin "$run")/asadmin" --interactive=false "$@"; }
DOMDIR="$(cygpath -m "$RUN/install/domains" 2>/dev/null || echo "$RUN/install/domains")"

{ jps -m 2>/dev/null | grep -F "/domains/$DOMAIN" | awk '{print $1}'; } | while read -r pid; do
  echo "kill 残留: $pid"; taskkill //F //PID "$pid" 2>/dev/null || true
done || true
rm -rf "$DOMDIR/$DOMAIN/osgi-cache"

( asadmin "$RUN" start-domain --domaindir "$DOMDIR" "$DOMAIN" >/dev/null 2>&1 ) &
end=$(( $(date +%s%3N) + 180000 ))
while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:4848" 2>/dev/null; do
  [ "$(date +%s%3N)" -gt "$end" ] && die "4848 未就绪"
  sleep 0.2
done
echo "== 部署 xml-diag.war =="
asadmin "$RUN" deploy --force=true "$WAR" > /tmp/diag-deploy.out 2>&1 || true
sleep 2
echo "== GET /xml-diag/diag =="
curl -s --max-time 15 "http://127.0.0.1:8080/xml-diag/diag" || echo "(失败)"
echo
asadmin "$RUN" stop-domain --host 127.0.0.1 --domaindir "$DOMDIR" "$DOMAIN" > /dev/null 2>&1 || true
{ jps -m 2>/dev/null | grep -F "/domains/$DOMAIN" | awk '{print $1}'; } | while read -r pid; do
  taskkill //F //PID "$pid" 2>/dev/null || true
done || true
echo "== 完成 =="
