#!/usr/bin/env bash
set -euo pipefail
export PATH="/home/kyle/toolchain/go/bin:$PATH"
rm -rf /home/kyle/etcd-fresh
cp -a "/mnt/d/shixi/分布式存储与文件系统/etcd-main" /home/kyle/etcd-fresh
cd /home/kyle/etcd-fresh
for f in client/v3/example_*_test.go client/v3/concurrency/example_*_test.go; do
  target=$(tr -d '\r\n' < "$f")
  echo "link candidate $f: ${target:0:12}" >&2
  if [[ "$target" == ../* ]]; then
    rm -f "$f"
    # The source is on a Windows mount without symlink metadata. Materialize
    # the recorded target in the native Linux checkout instead.
    cp -- "$(dirname "$f")/$target" "$f"
  fi
done
GOPATH=/mnt/c/Users/admin/go go test ./server/intelligence ./server/etcdserver/api/v3rpc
