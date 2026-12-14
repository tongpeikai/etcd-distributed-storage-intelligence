#!/usr/bin/env bash
set -euo pipefail
mkdir -p "$HOME/toolchain"
tar -C "$HOME/toolchain" -xzf /mnt/c/Users/admin/Downloads/go1.27.5.linux-amd64.tar.gz
export PATH="$HOME/toolchain/go/bin:$PATH"
rm -rf "$HOME/etcd-main"
cp -a "/mnt/d/shixi/分布式存储与文件系统/etcd-main" "$HOME/etcd-main"
cd "$HOME/etcd-main"
for f in client/v3/example_*_test.go client/v3/concurrency/example_*_test.go; do
  target=$(cat "$f")
  rm -f "$f"
  ln -s "$target" "$f"
done
GOPATH=/mnt/c/Users/admin/go PATH="$HOME/toolchain/go/bin:$PATH" go test ./server/intelligence ./server/etcdserver/api/v3rpc
