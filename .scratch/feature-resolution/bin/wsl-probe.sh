#!/usr/bin/env bash
# WSL 环境探测: JDK 位置/发行版资源/文件系统
set -u
echo "== /usr/lib/jvm =="
ls /usr/lib/jvm 2>/dev/null || echo "（无）"
echo "== 常见 JDK 位置 =="
for d in /opt/jdk* /opt/java* ~/jdk* ~/java* /usr/local/jdk*; do
  [ -d "$d" ] && echo "$d"
done
echo "== which 变体 =="
for c in java javac sdkSDK; do command -v "$c" 2>/dev/null; done
command -v sdk 2>/dev/null && ls ~/sdk 2>/dev/null | head -3
echo "== apt 缓存的 openjdk =="
ls /var/cache/apt/archives/*.deb 2>/dev/null | grep -ac openjdk || true
echo "== CPU/内存 =="
nproc; free -g | sed -n 2p
