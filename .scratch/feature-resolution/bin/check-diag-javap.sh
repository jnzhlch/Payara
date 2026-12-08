#!/usr/bin/env bash
# javap 反汇编验证诊断代码是否在部署 jar 中
set -u
mvn -N -q org.codehaus.mojo:exec-maven-plugin:3.1.0:exec -Dexec.executable="javap" \
  -Dexec.workingdir="D:/AIspace/Payara" \
  -Dexec.args="-c -p -cp D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install/payara7/glassfish/modules/nucleus-resources.jar org.glassfish.resourcebase.resources.util.ResourceManagerFactory" \
  > /tmp/nres-javap.txt 2>&1
N=$(grep -ac "candidateHandles" /tmp/nres-javap.txt)
echo "javap candidateHandles 命中: $N"
grep -a "ResourceDeployer 未匹配\|candidateHandles\|ldc" /tmp/nres-javap.txt | grep -a "String" | head -5
