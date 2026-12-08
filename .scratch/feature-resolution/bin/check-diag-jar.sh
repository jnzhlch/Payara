#!/usr/bin/env bash
# 验证部署的 nucleus-resources.jar 是否含诊断代码（candidateHandles 常量）
set -u
W="$(cd "$(dirname "$0")/.." && pwd)/work"
RUN="$W/../runs/m1-census"
mvn -N -q org.codehaus.mojo:exec-maven-plugin:3.1.0:exec -Dexec.executable="java" \
  -Dexec.workingdir="D:/AIspace/Payara" \
  -Dexec.args="-cp $W ReadZipText $RUN/install/payara7/glassfish/modules/nucleus-resources.jar org/glassfish/resourcebase/resources/util/ResourceManagerFactory.class" \
  > /tmp/nres-class.txt 2>&1
N=$(grep -ac "candidateHandles" /tmp/nres-class.txt)
echo "candidateHandles 命中: $N"
echo "target jar 时间: $(ls -la D:/AIspace/Payara/nucleus/resources/target/nucleus-resources.jar | awk '{print $6,$7,$8}')"
echo "modules jar 时间: $(ls -la $RUN/install/payara7/glassfish/modules/nucleus-resources.jar | awk '{print $6,$7,$8}')"
