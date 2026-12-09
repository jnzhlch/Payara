#!/usr/bin/env bash
# jsf-get.sh 换名 jsf-test2（绕开脏登记）
set -u
S="D:/AIspace/Payara/.scratch/feature-resolution/bin/jsf-get.sh"
cp "D:/AIspace/Payara/.scratch/feature-resolution/work/jsf-test.war" "D:/AIspace/Payara/.scratch/feature-resolution/work/jsf-test2.war"
sed -i 's|jsf-test\.war|jsf-test2.war|; s|undeploy jsf-test$|undeploy jsf-test2|; s|/jsf-test/index.xhtml|/jsf-test2/index.xhtml|' "$S"
echo "jsf-test2 引用: $(grep -ac jsf-test2 "$S")"
