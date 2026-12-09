#!/usr/bin/env bash
# probe3: jsf 域现状（web,jsf,admin-rest 声明）下 jsf 2 jar 的判定
set -u
W="D:/AIspace/Payara/.scratch/feature-resolution/work"
RUN="D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census"
echo "== 解 bootstrap =="
mvn -N -q org.codehaus.mojo:exec-maven-plugin:3.1.0:exec -Dexec.executable="jar" \
  -Dexec.workingdir="$W/probe3" \
  -Dexec.args="-xf D:/repo/fish/payara/server/internal/core/glassfish/7.2026.12-SNAPSHOT/glassfish-7.2026.12-SNAPSHOT.jar" 2>&1 | tail -1
echo "== jsf 清单参数 =="
echo "feature.bundles=jakarta.faces.jar,jsf-connector.jar" > "$W/jsf-diag.properties"
mvn -N -q org.codehaus.mojo:exec-maven-plugin:3.1.0:exec -Dexec.executable="java" \
  -Dexec.workingdir="D:/AIspace/Payara" \
  -Dexec.args="-cp $W/probe3 com.sun.enterprise.glassfish.bootstrap.osgi.Probe3 $RUN/install/payara7/glassfish/config/osgi.properties $RUN/install/domains/bench/config/osgi.properties $RUN/install/payara7/glassfish $RUN/install/domains/bench $W/jsf-diag.properties" \
  > /tmp/probe3-jsf.txt 2>&1
echo "== bundle 总数 =="
grep -ao "=2[0-9][0-9]\|=3[0-9][0-9]" /tmp/probe3-jsf.txt | head -2
echo "== jsf jar 判定 =="
grep -a "faces.jar\|jsf-connector" /tmp/probe3-jsf.txt | head -3
