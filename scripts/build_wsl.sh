#!/usr/bin/env bash
set -euo pipefail
cd "$HOME/etcd-fresh"
export PATH="$HOME/toolchain/go/bin:$PATH"
mkdir -p dist
GOPATH=/mnt/c/Users/admin/go CGO_ENABLED=0 go build -o dist/etcd-linux ./server/etcdmain
GOPATH=/mnt/c/Users/admin/go CGO_ENABLED=0 go build -o dist/etcdctl-linux ./etcdctl
cp dist/etcd-linux dist/etcdctl-linux /mnt/d/shixi/分布式存储与文件系统/etcd-main/dist/
