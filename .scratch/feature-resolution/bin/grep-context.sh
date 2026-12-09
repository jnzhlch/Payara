#!/usr/bin/env bash
# 在折叠 manifest 中找 jakarta.websocket 根包的所有出现位置（前后 100 字符）
set -u
F="D:/AIspace/Payara/.scratch/feature-resolution/work/wsapi-folded.txt"
mvn -N -q org.codehaus.mojo:exec-maven-plugin:3.1.0:exec -Dexec.executable="java" \
  -Dexec.workingdir="D:/AIspace/Payara/.scratch/feature-resolution/work" \
  -Dexec.args="-cp D:/AIspace/Payara/.scratch/feature-resolution/work ReadZipText D:/AIspace/Payara/.scratch/feature-resolution/runs/m1-census/install/payara7/glassfish/modules/jakarta.websocket-api.jar META-INF/MANIFEST.MF" \
  > "D:/AIspace/Payara/.scratch/feature-resolution/work/wsapi-raw.txt" 2>&1
python - <<'PY' 2>/dev/null || echo "(python 不可用, 改用 grep)"
PY
# java 不在通道, 用 awk 实现跨行折叠+定位
awk 'BEGIN{ORS=""} {sub(/\r$/,""); if (substr($0,1,1)==" ") {line=line substr($0,2)} else {if (line!="") print line "\n"; line=$0}} END{if(line!="") print line "\n"}' "D:/AIspace/Payara/.scratch/feature-resolution/work/wsapi-raw.txt" > "D:/AIspace/Payara/.scratch/feature-resolution/work/wsapi-folded2.txt"
echo "== 折叠2 后的 Export 行 =="
grep -a "^Export-Package" "D:/AIspace/Payara/.scratch/feature-resolution/work/wsapi-folded2.txt" | head -c 800
