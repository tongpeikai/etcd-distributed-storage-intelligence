#!/usr/bin/env bash
set -euo pipefail
cd /home/kyle/etcd-fresh
f=client/v3/example_test.go
target=$(tr -d '\r\n' < "$f")
echo "before=$target" >&2
cp "$(dirname "$f")/$target" /tmp/example_test.go.real
mv /tmp/example_test.go.real "$f"
echo "after=$(head -1 "$f")" >&2
