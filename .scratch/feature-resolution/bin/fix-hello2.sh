#!/usr/bin/env bash
# decouple-verify.sh 换名 hello2（绕开持久化脏登记——jsf-test2 先例）
set -u
S="D:/AIspace/Payara/.scratch/feature-resolution/bin/decouple-verify.sh"
cp "D:/AIspace/Payara/.scratch/feature-resolution/work/hello.war" "D:/AIspace/Payara/.scratch/feature-resolution/work/hello2.war"
sed -i 's|HELLO_WAR="$PROG/work/hello.war"|HELLO_WAR="$PROG/work/hello2.war"|; s|asadmin "$RUN" undeploy hello >|asadmin "$RUN" undeploy hello2 >|; s|/hello/hello|/hello2/hello|g; s|hello-feature-web\*)|hello-feature-web*)|' "$S"
echo "hello2 引用: $(grep -ac hello2 "$S")  GET 路径: $(grep -ao '/hello2/hello' "$S" | head -1)"
