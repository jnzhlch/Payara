#!/usr/bin/env bash
# 全量对照实验（PLAN.md bug B 2026-12-08 修订）: 无声明(=全量 344 bundle)域部署 ejb-hello.war
# 判定 bug B（DefaultManagedExecutorService lookup null ComponentInvocation）是否裁剪引入:
#   全量同样失败 → 通用问题（非特性化引入）
#   全量成功     → 裁剪引入（深挖 invocation manager/组件上下文链路）
# 用法: full-profile-control.sh [run_label]   （改声明前自动备份 .fullbak）
set -euo pipefail

PROG="$(cd "$(dirname "$0")/.." && pwd)"
RUNS="$PROG/runs"
LABEL="${1:-m1-census}"
DOMAIN="bench"
RUN="$RUNS/$LABEL"

die() { echo "control: $*" >&2; exit 1; }
gf_bin() {
  if   [ -d "$RUN/install/glassfish/bin" ];      then echo "$RUN/install/glassfish/bin"
  elif [ -d "$RUN/install/payara7/glassfish/bin" ]; then echo "$RUN/install/payara7/glassfish/bin"
  else die "找不到 glassfish/bin"; fi
}
asadmin() { local run="$1"; shift; sh "$(gf_bin "$run")/asadmin" --interactive=false "$@"; }
DOMDIR="$(cygpath -m "$RUN/install/domains" 2>/dev/null || echo "$RUN/install/domains")"
OSGIPROPS="$DOMDIR/$DOMAIN/config/osgi.properties"
LOG="$DOMDIR/$DOMAIN/logs/server.log"

# 残留 JVM 清理
{ jps -m 2>/dev/null | grep -F "/domains/$DOMAIN" | awk '{print $1}'; } | while read -r pid; do
  echo "kill 残留: $pid"; taskkill //F //PID "$pid" 2>/dev/null || true
done || true

echo "== 清声明（无声明=全量默认）=="
[ -f "$OSGIPROPS.fullbak" ] || cp "$OSGIPROPS" "$OSGIPROPS.fullbak"
grep -v "^payara\.feature\." "$OSGIPROPS" > "$OSGIPROPS.new" && mv "$OSGIPROPS.new" "$OSGIPROPS"
grep -c "^payara\.feature\." "$OSGIPROPS" | { read -r n; echo "  剩余声明行: $n"; } || true
rm -rf "$DOMDIR/$DOMAIN/osgi-cache"
find "$DOMDIR/$DOMAIN/autodeploy" -name "*.war" -delete 2>/dev/null || true

LOG_BEFORE=$(stat -c %s "$LOG" 2>/dev/null || echo 0)
echo "== 启动全量域 =="
( asadmin "$RUN" start-domain --domaindir "$DOMDIR" "$DOMAIN" >/dev/null 2>&1 ) &
end=$(( $(date +%s%3N) + 180000 ))
while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:4848" 2>/dev/null; do
  [ "$(date +%s%3N)" -gt "$end" ] && die "4848 未就绪"
  sleep 0.2
done
echo "  就绪"
grep -ac "特性解析" "$LOG" >/dev/null 2>&1 || true

echo "== 部署 ejb-hello.war =="
asadmin "$RUN" deploy --force=true "$PROG/work/ejbonly/ejb-hello.war" > /tmp/control-deploy.out 2>&1 || true
sleep 3
BODY=$(curl -s --max-time 15 "http://127.0.0.1:8080/ejb-hello/hello" || echo "(连接失败)")
echo "  GET → $(echo "$BODY" | head -c 120)"
case "$BODY" in
  EJB-OK*) echo "== 结论: 全量域 EJB-OK → bug B 为裁剪引入 ==" ;;
  *)       echo "== 结论: 全量域同样失败 → bug B 疑似通用问题（查 /tmp/control-deploy.out 与日志切片）==" ;;
esac
tail -c +$((LOG_BEFORE + 1)) "$LOG" > /tmp/control-slice.log 2>/dev/null || true
grep -ac "SEVERE\|严重" /tmp/control-slice.log | { read -r n; echo "  本轮 SEVERE 行数: $n"; } || true
grep -aA6 "WeldDeployer load method" /tmp/control-slice.log | head -10 || true

echo "== 停域 =="
asadmin "$RUN" stop-domain --host 127.0.0.1 --domaindir "$DOMDIR" "$DOMAIN" > /dev/null 2>&1 || true
echo "完成（声明备份: $OSGIPROPS.fullbak）"
