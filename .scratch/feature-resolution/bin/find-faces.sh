#!/usr/bin/env bash
# cache 与 modules 双查: jakarta.faces/jsf-connector 的安装与描述符状态
set -u
CACHE="D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install/domains/bench/osgi-cache/felix"
echo "== cache 中找 jakarta.faces 类 =="
mvn -N -q org.codehaus.mojo:exec-maven-plugin:3.1.0:exec -Dexec.executable="java" \
  -Dexec.workingdir="D:/AIspace/Payara" \
  -Dexec.args="-cp D:/AIspace/Payara/.scratch/feature-resolution/work SearchJars $CACHE jakarta/faces/webapp/FacesServlet.class" \
  2>&1 | grep -av "^\[" | head -3
echo "== jsf-connector 的 hk2 描述符 =="
mvn -N -q org.codehaus.mojo:exec-maven-plugin:3.1.0:exec -Dexec.executable="java" \
  -Dexec.workingdir="D:/AIspace/Payara/.scratch/feature-resolution/work" \
  -Dexec.args="-cp D:/AIspace/Payara/.scratch/feature-resolution/work ListZipEntries D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install/payara7/glassfish/modules/jsf-connector.jar hk2-locator" \
  2>&1 | grep -av "^\[" | head -3
