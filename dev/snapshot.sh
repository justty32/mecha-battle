#!/usr/bin/env bash
# Linux 的 headless 2D 快照入口，對應 dev/snapshot.ps1；輸出 .local/snapshots/。
# 用法：bash dev/snapshot.sh [fixture|sim]
set -u
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
source=${1:-fixture}
case $source in fixture|sim) ;; *) echo "用法：bash dev/snapshot.sh [fixture|sim]"; exit 2 ;; esac
out="$repo/.local/snapshots"; log="$repo/.local/tmp/snapshot.log"
mkdir -p "$out" "$repo/.local/tmp"
timeout -k 5 180 bash "$repo/dev/godot.sh" --headless --path "$repo/game" \
  --script res://tools/snapshot.gd -- --out "$out" "--source=$source" >"$log" 2>&1
code=$?
[[ $code -ne 75 ]] || { echo 'GODOT BUSY'; exit 75; }
grep '^SNAPSHOT ' "$log"
if [[ $code -ne 0 ]] || grep -qE 'SCRIPT ERROR|Parse Error' "$log"; then
  echo "SNAPSHOT FAIL: exit=$code（見 $log）"; exit 1
fi
echo "SNAPSHOT OK ($source)"
