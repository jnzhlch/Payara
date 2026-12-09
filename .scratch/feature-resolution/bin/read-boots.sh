#!/usr/bin/env bash
# 读全部 slim-boot 启动日志
set -u
for f in $(ls -t /tmp/slim-boot-*.log 2>/dev/null | head -3); do
  echo "== $f ($(stat -c %s "$f") 字节) =="
  head -c 400 "$f"
  echo
done
