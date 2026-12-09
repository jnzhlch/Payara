#!/usr/bin/env bash
# WSL 环境搭建: 发行版+域 → WSL 原生 FS（真实 Linux I/O）→ 启动+部署验证
# 跑法: wsl -d Ubuntu-26.04 bash /mnt/d/AIspace/Payara/.scratch/feature-resolution/bin/wsl-setup.sh
set -u
SRC="/mnt/d/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install"
DST="/home/zlc/payara-slim-bench/install"
WAR_SRC="/mnt/d/AIspace/Payara/.scratch/feature-resolution/work/hello2.war"
GF="$DST/payara7/glassfish/bin/asadmin"
DOMDIR="$DST/domains"

echo "== 1/4 rsync 发行版+域（排除 logs/osgi-cache）=="
command -v rsync > /dev/null || { echo "无 rsync, 用 cp"; mkdir -p "$DST"; cp -r "$SRC/payara7" "$DST/payara7"; cp -r "$SRC/domains" "$DST/domains"; }
if command -v rsync > /dev/null; then
  mkdir -p "$DST"
  rsync -a --exclude logs --exclude osgi-cache "$SRC/payara7" "$DST/"
  rsync -a --exclude logs --exclude osgi-cache "$SRC/domains" "$DST/"
fi
echo "  拷贝完成: $(du -sh "$DST" 2>/dev/null | awk '{print $1}')"

echo "== 2/4 清残留登记与 cache（干净起点）=="
rm -rf "$DOMDIR/bench/osgi-cache"
# 应用登记清零（WSL 下重新部署）；featureManager 残留声明一并清（声明通道合并是并集）
rm -rf "$DOMDIR/bench/applications"/* 2>/dev/null
sed -i '/<application ref=/d; /<application /d' "$DOMDIR/bench/config/domain.xml" 2>/dev/null
sed -i '/<feature-manager/d' "$DOMDIR/bench/config/domain.xml" 2>/dev/null
find "$DOMDIR/bench/autodeploy" -name "*.war" -delete 2>/dev/null

echo "== 2.5/4 配置路径修正（Windows→WSL）=="
WINP='D:\AIspace\Payara\.scratch\feature-resolution\runs\m1-census\install'
WINP_ESC="${WINP//\\/\\\\}"   # 反斜杠转义为 sed 字面量
WINP2='D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install'
for cfg in "$DOMDIR/bench/config/domain.xml" "$DOMDIR/bench/config/osgi.properties" \
           "$DOMDIR/bench/config/logging.properties" \
           "$DOMDIR/bench/config/feature-manager.xml"; do
  [ -f "$cfg" ] && sed -i "s|$WINP_ESC|$DST|g; s|$WINP2|$DST|g" "$cfg"
done
echo "  残留 Windows 路径引用: $(grep -rlc 'AIspace' "$DOMDIR/bench/config/" 2>/dev/null | wc -l) 个文件"

echo "== 3/4 启动验证（web-slim,admin-rest 声明）=="
OP="$DOMDIR/bench/config/osgi.properties"
grep -v "^payara\.feature\." "$OP" > "$OP.tmp"
printf 'payara.feature.web-slim=true\npayara.feature.admin-rest=true\n' >> "$OP.tmp"
mv "$OP.tmp" "$OP"
( sh "$GF" --interactive=false start-domain --domaindir "$DOMDIR" bench > /tmp/wsl-boot.log 2>&1 ) &
end=$(( $(date +%s%3N) + 240000 ))
while ! curl -s -o /dev/null --max-time 2 "http://127.0.0.1:4848" 2>/dev/null; do
  [ "$(date +%s%3N)" -gt "$end" ] && { echo "4848 未就绪——boot 日志:"; tail -5 /tmp/wsl-boot.log; exit 1; }
  sleep 0.2
done
echo "  4848 就绪"

echo "== 4/4 部署 hello2.war + GET 验证 =="
cp "$WAR_SRC" /home/zlc/payara-slim-bench/hello2.war
sh "$GF" --interactive=false undeploy hello2 > /dev/null 2>&1
sh "$GF" --interactive=false deploy --force=true /home/zlc/payara-slim-bench/hello2.war > /tmp/wsl-deploy.out 2>&1
sleep 5
BODY=$(curl -s --max-time 15 "http://127.0.0.1:8080/hello2/hello")
echo "GET /hello2/hello → $(echo "$BODY" | head -c 120)"
sh "$GF" --interactive=false stop-domain --host 127.0.0.1 --domaindir "$DOMDIR" bench > /dev/null 2>&1
echo "== 完成: WSL 环境就绪, 后续跑 wsl-slim-bench.sh =="