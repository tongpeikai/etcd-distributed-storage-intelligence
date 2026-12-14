#!/usr/bin/env bash
set -euxo pipefail
cd "$HOME/etcd-fresh"
f=client/v3/example_test.go
target=$(tr -d '\r\n' < "$f")
rm -f "$f"
cp "$(dirname "$f")/$target" "$f"
head -2 "$f"
