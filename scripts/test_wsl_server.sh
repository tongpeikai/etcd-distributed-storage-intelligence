#!/usr/bin/env bash
set -euo pipefail
cd /home/kyle/etcd-fresh
export PATH="/home/kyle/toolchain/go/bin:$PATH"
GOPATH=/mnt/c/Users/admin/go go test ./server/etcdserver -run '^TestNonexistent$'
