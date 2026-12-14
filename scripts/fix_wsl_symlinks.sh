#!/usr/bin/env bash
set -euo pipefail
cd "$HOME/etcd-main"
for f in client/v3/example_*_test.go client/v3/concurrency/example_*_test.go; do
  target=$(tr -d '\r\n' < "$f")
  rm -f "$f"
  ln -s "$target" "$f"
done
readlink -f client/v3/example_test.go
