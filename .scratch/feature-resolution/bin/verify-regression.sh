#!/usr/bin/env bash
# 运行时装配回归验证 — feature-resolution bug B（PLAN.md 2026-12-08 修订）
#
# 背景: bug A 已翻案（16 jar 全真已装, delta=0 是正确幂等行为; concurro 经内核闭包
#       启动期已装已激活）→ 本脚本改为直接验证 bug B 纯绑定链路:
#
# 序列:
#   1. 部署补丁: nucleus/core/kernel/target/kernel.jar → 测试域 modules/（备份原 jar）
#   2. 域级 osgi.properties 重置为三特性声明（admin-rest,jpa,web），清 Felix cache
#   3. 记录 domain.xml 基线 → 启动域
#   4. 部署 ejb-hello.war → GET /ejb-hello/hello 期望 EJB-OK
#      （bug B 复现点: 若报 DefaultManagedExecutorService NameNotFound → 绑定链路问题确认;
#        若 EJB-OK → 之前的失败另有原因, 对比 server.log）
#   5. payara-add-feature ejb-lite → 期望「增量=0」（16 jar 全已装 = 幂等正确）+
#      Rebinder 事件触发 ConfigBeanInstaller 重跑（补装 default MES 片段 → 绑定补上）
#   6. 重新 GET /ejb-hello/hello → 若 4 失败而此处成功 → bug B 修复生效
#   7. 对比 domain.xml → 期望未被 Rebinder 重写（ignorePersisting）
#   8. 切片 server.log 报告 SEVERE 与补装/绑定日志; 停域（127.0.0.1）
#
# 用法: verify-regression.sh [run_label]   # 默认 m1-census
# 前置: mvn -DskipTests clean package -f nucleus/core/kernel/pom.xml 已构建
# 现场: 结束后声明/kernel.jar 不还原（供检查）; 手动还原 = 恢复备份文件
set -euo pipefail

PROG="$(cd "$(dirname "$0")/.." && pwd)"
RUNS="$PROG/runs"
LABEL="${1:-m1-census}"
DOMAIN="bench"
RUN="$RUNS/$LABEL"
KERNEL_JAR="${KERNEL_JAR:-D:/AIspace/Payara/nucleus/core/kernel/target/kernel.jar}"
HELLO_WAR="$PROG/work/ejbonly/ejb-hello.war"

die() { echo "verify: $*" >&2; exit 1; }
now_ms() { date +%s%3N; }

gf_bin() {
  if   [ -d "$RUN/install/glassfish/bin" ];      then echo "$RUN/install/glassfish/bin"
  elif [ -d "$RUN/install/payara7/glassfish/bin" ]; then echo "$RUN/install/payara7/glassfish/bin"
  else die "找不到 glassfish/bin: $RUN/install"; fi
}
asadmin() { local run="$1"; shift; sh "$(gf_bin "$run")/asadmin" --interactive=false "$@"; }
dom_dir() { cygpath -m "$RUN/install/domains" 2>/dev/null || echo "$RUN/install/domains"; }

wait_http() {  # $1=url $2=timeout_s → stdout: elapsed_ms; 超时 return 1
  local url="$1" t0 end
  t0=$(now_ms); end=$(( t0 + $2 * 1000 ))
  while :; do
    if curl -s -o /dev/null --max-time 2 "$url" 2>/dev/null; then
      echo $(( $(now_ms) - t0 )); return 0
    fi
    [ "$(now_ms)" -gt "$end" ] && return 1
    sleep 0.05
  done
}
wait_http_down() {  # 停机探测统一 127.0.0.1（残留 JVM 锁 osgi-cache 教训）
  local url="$1" end
  end=$(( $(now_ms) + $2 * 1000 ))
  while curl -s -o /dev/null --max-time 2 "$url" 2>/dev/null; do
    [ "$(now_ms)" -gt "$end" ] && return 1
    sleep 0.2
  done
}
md5() { md5sum "$1" 2>/dev/null | cut -d' ' -f1; }
kill_stale() {  # 残留 JVM 按域目录名匹配（M1 教训: 僵死进程锁 osgi-cache 造成「裁剪无效」假象）
  { jps -m 2>/dev/null | grep -F "/domains/$DOMAIN" | awk '{print $1}'; } | while read -r pid; do
    echo "kill 残留 JVM: $pid"; taskkill //F //PID "$pid" 2>/dev/null || kill -9 "$pid" 2>/dev/null || true
  done || true   # pipefail 下无匹配(grep=1)也是常态, 兜底
}

[ -d "$RUN/install" ] || die "run 不存在: $RUN（先 bench.sh setup）"
[ -f "$KERNEL_JAR" ] || die "kernel 构建产物不存在: $KERNEL_JAR（先 mvn -DskipTests clean package -f nucleus/core/kernel/pom.xml）"
[ -f "$HELLO_WAR" ] || die "测试应用不存在: $HELLO_WAR"

DOMDIR="$(dom_dir "$RUN")"
DOMCFG="$DOMDIR/$DOMAIN/config"
OSGIPROPS="$DOMCFG/osgi.properties"
LOG="$DOMDIR/$DOMAIN/logs/server.log"
[ -f "$OSGIPROPS" ] || die "域级 osgi.properties 不存在: $OSGIPROPS"

echo "== 1/7 部署补丁 kernel.jar =="
[ -f "$DOMDIR/kernel.jar.bak" ] || cp "$(gf_bin "$RUN")/../modules/kernel.jar" "$DOMDIR/kernel.jar.bak" || die "备份原 kernel.jar 失败"
cp "$KERNEL_JAR" "$(gf_bin "$RUN")/../modules/kernel.jar" || die "部署 kernel.jar 失败"

echo "== 2/7 重置三特性声明 + 清 Felix cache =="
kill_stale   # 必须在 rm cache 之前 — 残留 JVM 锁 bundle.jar 会导致 Device or resource busy
[ -f "$DOMCFG/osgi.properties.bak" ] || cp "$OSGIPROPS" "$DOMCFG/osgi.properties.bak"
grep -v "^payara\.feature\." "$OSGIPROPS" > "$OSGIPROPS.tmp"
printf 'payara.feature.admin-rest=true\npayara.feature.jpa=true\npayara.feature.web=true\n' >> "$OSGIPROPS.tmp"
mv "$OSGIPROPS.tmp" "$OSGIPROPS"
rm -rf "$DOMDIR/$DOMAIN/osgi-cache"
find "$DOMDIR/$DOMAIN/autodeploy" -name "*.war" -delete 2>/dev/null || true

echo "== 3/7 domain.xml 基线 + 启动 =="
md5 "$DOMDIR/$DOMAIN/config/domain.xml" > /tmp/verify-dxml-before.txt
LOG_BEFORE=$(stat -c %s "$LOG" 2>/dev/null || echo 0)
( asadmin "$RUN" start-domain --domaindir "$DOMDIR" "$DOMAIN" >/dev/null 2>&1 ) &
ms=$(wait_http "http://127.0.0.1:4848" 180) || die "4848 未就绪（查 $LOG）"
echo "  域启动: 4848 就绪 ${ms}ms"

echo "== 4/7 部署 ejb-hello.war（bug B 复现点）=="
asadmin "$RUN" deploy --force=true "$HELLO_WAR" > /tmp/verify-deploy.out 2>&1 || true
sleep 3
BODY=$(curl -s --max-time 15 "http://127.0.0.1:8080/ejb-hello/hello" || echo "(连接失败)")
echo "  GET /ejb-hello/hello → ${BODY:-空}"
case "$BODY" in
  EJB-OK*) echo "  ✓ 启动期 EJB 部署即通 — 之前 11-25 失败另有原因, 对比 server.log" ;;
  *)       echo "  !! 失败（bug B 复现）— 继续第 5 步验证 Rebinder 补绑" ;;
esac

echo "== 5/7 payara-add-feature ejb-lite（期望 增量=0 + Rebinder 补绑）=="
asadmin "$RUN" payara-add-feature ejb-lite || true
sleep 2
tail -c +$((LOG_BEFORE + 1)) "$LOG" | grep -a "特性装配" || die "未见装配日志"
tail -c +$((LOG_BEFORE + 1)) "$LOG" | grep -a "增量=0" >/dev/null \
  || echo "  !! 增量≠0 — 清单状态与预期不符, 核对"
tail -c +$((LOG_BEFORE + 1)) "$LOG" | grep -a "安装器\|Rebinder\|config bean" | head -3 || echo "  （未见 Rebinder 日志）"

echo "== 6/7 重试 EJB 调用（Rebinder 补绑后）=="
asadmin "$RUN" redeploy --force=true "$HELLO_WAR" > /dev/null 2>&1 || true
sleep 3
BODY2=$(curl -s --max-time 15 "http://127.0.0.1:8080/ejb-hello/hello" || echo "(连接失败)")
echo "  GET /ejb-hello/hello → ${BODY2:-空}"
case "$BODY2" in
  EJB-OK*) [ "$BODY" = "$BODY2" ] && echo "  ✓ 两次均通" || echo "  ✓✓ 第 4 步失败 → 此处通 = bug B 修复生效（Rebinder 补绑成功）" ;;
  *)       echo "  !! 仍失败 — Rebinder 补绑未生效, 深查绑定链路（PLAN.md bug B 调查结论）" ;;
esac

echo "== 7/7 核对 domain.xml 未被重写 =="
BEFORE=$(cut -d' ' -f1 /tmp/verify-dxml-before.txt); AFTER=$(md5 "$DOMDIR/$DOMAIN/config/domain.xml")
[ "$BEFORE" = "$AFTER" ] && echo "  ✓ domain.xml 未变（ignorePersisting 生效）" \
                        || echo "  !! domain.xml 被重写 — diff 检查 $DOMDIR/$DOMAIN/config/domain.xml"

echo "== server.log 本轮切片报告 =="
SLICE=/tmp/verify-slice.log
tail -c +$((LOG_BEFORE + 1)) "$LOG" > "$SLICE" || true
grep -ac "SEVERE\|严重" "$SLICE" | { read -r n; echo "  SEVERE 行数: $n"; }
grep -a "Rebinder\|config bean\|补装\|安装器" "$SLICE" | head -5 || echo "  （未见 Rebinder/补装日志）"

echo "== 停域 =="
asadmin "$RUN" stop-domain --host 127.0.0.1 --domaindir "$DOMDIR" "$DOMAIN" > /dev/null 2>&1 || true
wait_http_down "http://127.0.0.1:4848" 60 || { echo "  （停机探测超时, kill 残留 JVM）"; kill_stale; }
echo "== 完成: 现场保留（声明/kernel.jar 备份在 $DOMCFG/osgi.properties.bak 与 $DOMDIR/kernel.jar.bak）=="
