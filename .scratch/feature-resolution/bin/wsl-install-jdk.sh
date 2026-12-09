#!/usr/bin/env bash
# WSL 安装 openjdk-21（root）
set -u
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq 2>&1 | tail -1
apt-get install -y -qq openjdk-21-jdk-headless 2>&1 | tail -2
echo "== 安装结果 =="
ls /usr/lib/jvm/ 2>/dev/null
java -version 2>&1 | head -2
