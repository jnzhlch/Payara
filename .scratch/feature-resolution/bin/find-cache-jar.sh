#!/usr/bin/env bash
# 在 Felix cache 里找 wasp 的 bundle 记录（bundleXXX/version0.0/bundle.jar 是发行版 jar 副本）
set -u
CACHE="D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install/domains/bench/osgi-cache/felix"
mvn -N -q org.codehaus.mojo:exec-maven-plugin:3.1.0:exec -Dexec.executable="java" \
  -Dexec.workingdir="D:/AIspace/Payara" \
  -Dexec.args="-cp D:/AIspace/Payara/.scratch/feature-resolution/work SearchJars $CACHE org/glassfish/wasp/JspServlet.class" \
  2>&1 | grep -av "^\[" | head -5
