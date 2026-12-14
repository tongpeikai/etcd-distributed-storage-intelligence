#!/usr/bin/env bash
set -euo pipefail
cd /home/kyle/etcd-fresh
export PATH=/home/kyle/toolchain/go/bin:$PATH
mkdir -p dist
GOPATH=/mnt/c/Users/admin/go CGO_ENABLED=0 go build -o dist/etcdutl-linux ./etcdutl
chmod +x dist/etcdutl-linux
cp dist/etcdutl-linux /mnt/d/shixi/分布式存储与文件系统/etcd-main/dist/
