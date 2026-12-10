#!/usr/bin/env bash
# 部署诊断版 glassfish.jar → WSL → 启动 → 读声明来源诊断
set -u
RUN="/home/zlc/payara-slim-bench/install"
GF="$RUN/payara7/glassfish/bin/asadmin"
DOMDIR="$RUN/payara7/glassfish/domains"
SRC="/mnt/d/AIspace/Payara/nucleus/core/bootstrap/target/glassfish.jar"
[ -f "$RUN/payara7/glassfish/modules/glassfish.jar.orig" ] || cp "$RUN/payara7/glassfish/modules/glassfish.jar" "$RUN/payara7/glassfish/modules/glassfish.jar.orig"
cp "$SRC" "$RUN/payara7/glassfish/modules/glassfish.jar"
rm -rf "$DOMDIR/bench/osgi-cache"
OP="$DOMDIR/bench/config/osgi.properties"
grep -v "^payara\.feature\." "$OP" > "$OP.tmp"
printf 'payara.feature.web-slim=true\npayara.feature.admin-rest=true\n' >> "$OP.tmp"
mv "$OP.tmp" "$OP"
# featureManager 残留声明清除（rsync 重拷会覆盖回来, 每次启动前都要清）
sed -i '/<feature-manager/d' "$DOMDIR/bench/config/domain.xml"
( sh "$GF" --interactive=false start-domain --verbose bench > /home/zlc/payara-slim-bench/logs-wsl/vb-diag.log 2>&1 ) &
end=$(( $(date +%s%3N) + 200000 ))
while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:4848" 2>/dev/null; do
  [ "$(date +%s%3N)" -gt "$end" ] && break
  sleep 0.2
done
sh "$GF" --interactive=false stop-domain --host 127.0.0.1 bench > /dev/null 2>&1
echo "== 声明来源诊断 + 解析行 =="
grep -a "声明来源诊断\|特性解析" /home/zlc/payara-slim-bench/logs-wsl/vb-diag.log | head -3
