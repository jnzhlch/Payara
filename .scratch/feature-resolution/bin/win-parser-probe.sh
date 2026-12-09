#!/usr/bin/env bash
# Windows 侧对照探针: Windows JDK 编译+跑, 对照原版 domain.xml
set -u
JDK="D:/Java/jdk-21.0.12.1"
W="D:/AIspace/Payara/.scratch/feature-resolution/work"
GF_LIB="D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install/payara7/glassfish/modules"
"$JDK/bin/javac" -encoding UTF-8 -cp "$GF_LIB/common-util.jar" -d "$W" "D:/AIspace/Payara/.scratch/feature-resolution/bin/ParserProbe.java" 2>&1 | head -3
echo "== Windows JDK + 原版 domain.xml（实例 bench）=="
"$JDK/bin/java" -cp "$W;$GF_LIB/common-util.jar" ParserProbe "D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install/domains/bench/config/domain.xml" bench 2>&1 | head -4
echo "== Windows JDK + WSL 侧 domain.xml =="
"$JDK/bin/java" -cp "$W;$GF_LIB/common-util.jar" ParserProbe "D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install/domains/bench/config/domain.xml.wslcopy" bench 2>&1 | head -4
