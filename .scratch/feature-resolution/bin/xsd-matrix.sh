#!/usr/bin/env bash
# bug C XSD 矩阵（PLAN.md 2026-12-07）: 四 case 独立 JVM
# case1  FSP on 无属性      → 期望 FAILED（复刻服务器行为基线）
# case2a FSP + javax...=all → 预期 PASS（反证基线: JDK 内置实现读 javax 前缀）
# case2b FSP + jakarta...=all → ? （JDK 21 是否读 jakarta 前缀待定）
# case4  无 FSP             → 期望 PARSE OK（FSP 关闭即无限制）
W="$(cd "$(dirname "$0")/.." && pwd)/work"
XML="$W/jpaonly/WEB-INF/classes/META-INF/persistence.xml"
M2="D:/repo/fish/payara/server/internal/core/glassfish/7.2026.12-SNAPSHOT/glassfish-7.2026.12-SNAPSHOT.jar"
[ -f "$W/XsdRepro2.class" ] || {
  echo "== 编译 =="
  mvn -N -q org.codehaus.mojo:exec-maven-plugin:3.1.0:exec -Dexec.executable="javac" \
    -Dexec.workingdir="D:/AIspace/Payara" \
    -Dexec.args="-encoding UTF-8 -d $W $W/XsdRepro2.java"
}
run() {  # $1=label  $2..=java 参数
  local label="$1"; shift
  local args="-cp $W"
  local a
  for a in "$@"; do args="$args $a"; done
  mvn -N -q org.codehaus.mojo:exec-maven-plugin:3.1.0:exec -Dexec.executable="java" \
    -Dexec.workingdir="D:/AIspace/Payara" \
    -Dexec.args="$args XsdRepro2 $XML" 2>&1 | grep -a "PARSE\|FAILED" | sed "s/^/  $label /"
}
echo "== bug C XSD 矩阵 =="
run "case1  FSP无属性           :"
run "case2a FSP+javax...=all   :" "-Djavax.xml.accessExternalSchema=all"
run "case2b FSP+jakarta...=all :" "-Djakarta.xml.accessExternalSchema=all"
run "case4  无FSP               :" "-Dxsd.fsp=off"
echo "== 完成 =="
