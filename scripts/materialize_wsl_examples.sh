#!/usr/bin/env bash
set -euo pipefail
cd /home/kyle/etcd-fresh
for f in client/v3/example_*_test.go client/v3/concurrency/example_*_test.go; do
  target=$(tr -d '\r\n' < "$f")
  if [[ "$target" == ../* || "$target" == ../../* || "$target" == ../../../* ]]; then
    tmp=$(mktemp)
    cp "$(dirname "$f")/$target" "$tmp"
    mv "$tmp" "$f"
  fi
done
