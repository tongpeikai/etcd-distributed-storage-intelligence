#!/usr/bin/env bash
set -e
ls -l "$HOME/etcd-intelligence-smoke" || true
for f in "$HOME"/etcd-intelligence-smoke/*.log; do
  echo "==== $f"
  tail -10 "$f"
done
head -1 /home/kyle/etcd-fresh/client/v3/example_test.go
