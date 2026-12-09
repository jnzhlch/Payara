#!/usr/bin/env bash
# WSL 侧直接跑 FeatureResolver.applyTo（Probe3 类跨平台字节码, Linux classpath 冒号分隔）
set -u
W="/mnt/d/AIspace/Payara/.scratch/feature-resolution/work"
RUN="/home/zlc/payara-slim-bench/install"
GFJAR="$RUN/payara7/glassfish/modules/glassfish.jar"
echo "== WSL 侧 applyTo（读 WSL 侧两份 osgi.properties 现状）=="
java -cp "$W/probe3:$GFJAR" com.sun.enterprise.glassfish.bootstrap.osgi.Probe3 \
  "$RUN/payara7/glassfish/config/osgi.properties" \
  "$RUN/domains/bench/config/osgi.properties" \
  "$RUN/payara7/glassfish" \
  "$RUN/domains/bench" \
  "$W/../verified-features/web-slim.properties" 2>&1 | head -8
