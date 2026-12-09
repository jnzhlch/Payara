#!/usr/bin/env bash
# probe3 实证: resolver 在 refine 域现状下的闭包（含 wasp?）
# classpath 单条目: bootstrap jar 解进 probe3 目录（避免 Windows -cp 分号被截断）
set -u
W="D:/AIspace/Payara/.scratch/feature-resolution/work"
RUN="D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census"
BOOT="D:/repo/fish/payara/server/internal/core/glassfish/7.2026.12-SNAPSHOT/glassfish-7.2026.12-SNAPSHOT.jar"
echo "== 解 bootstrap jar 进 probe3 classpath =="
mvn -N -q org.codehaus.mojo:exec-maven-plugin:3.1.0:exec -Dexec.executable="jar" \
  -Dexec.workingdir="$W/probe3" \
  -Dexec.args="-xf $BOOT" 2>&1 | tail -2
mvn -N -q org.codehaus.mojo:exec-maven-plugin:3.1.0:exec -Dexec.executable="java" \
  -Dexec.workingdir="D:/AIspace/Payara" \
  -Dexec.args="-cp $W/probe3 com.sun.enterprise.glassfish.bootstrap.osgi.Probe3 $RUN/install/payara7/glassfish/config/osgi.properties $RUN/install/domains/bench/config/osgi.properties $RUN/install/payara7/glassfish $RUN/install/domains/bench $W/../verified-features/web.properties" \
  > /tmp/probe3-web.txt 2>&1
echo "== bundle 总数 =="
grep -ao "=2[0-9][0-9]" /tmp/probe3-web.txt | head -2
echo "== wasp 判定 =="
grep -a "wasp" /tmp/probe3-web.txt | head -2
echo "== 闭包 =="
grep -ao "\[admin-rest[^]]*\]" /tmp/probe3-web.txt | head -2
