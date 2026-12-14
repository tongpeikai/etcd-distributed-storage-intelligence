#!/usr/bin/env bash
set -euo pipefail
cd "$HOME/etcd-fresh"
export PATH="$HOME/toolchain/go/bin:$PATH"
GOPATH=/mnt/c/Users/admin/go go test ./server/etcdserver/api/v3rpc
