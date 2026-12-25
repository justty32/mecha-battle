#!/usr/bin/env bash
# Linux 的 Godot 啟動包裝（Windows 用 dev/godot.ps1）。所有 Godot 指令都經這支。
# 1. 找執行檔：$GODOT_BIN → repo 根的 4.7.2 Linux 版 → PATH 上的 godot-mono／godot4／godot。
# 2. 只在本行程把 XDG_*_HOME、TMPDIR 指到 .local/godot/，Godot 的使用者資料不寫到 repo 外。
# 3. 用 flock 保證每條道（GODOT_LANE，缺省一條）同時最多 1 個；等 120 秒仍被佔印 GODOT BUSY、exit 75。行程結束鎖自動放，不留殘鎖。
# 用法：bash dev/godot.sh <Godot 引數...>
set -u
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

exe=${GODOT_BIN:-}
if [[ -z $exe ]]; then
  for c in "$repo/Godot_v4.7.2-stable_linux.x86_64" godot-mono godot4 godot; do
    exe=$(command -v "$c") && break
  done
fi
if [[ -z $exe ]] || ! command -v "$exe" >/dev/null; then
  echo "GODOT EXE MISSING: ${exe:-設 GODOT_BIN，或安裝 godot-mono／godot}"
  exit 2
fi

# GODOT_LANE=<名>：走另一條道（自己的鎖與使用者資料），可和別條同時跑；同一條道仍一次一個。
lane=${GODOT_LANE:+-$GODOT_LANE}
home="$repo/.local/godot$lane"
export XDG_DATA_HOME="$home/data" XDG_CONFIG_HOME="$home/config" XDG_CACHE_HOME="$home/cache" TMPDIR="$home/temp"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$TMPDIR" "$repo/.local/locks"

exec 9>>"$repo/.local/locks/godot$lane.flock"
flock -w "${GODOT_LOCK_WAIT:-120}" 9 || { echo 'GODOT BUSY'; exit 75; }
exec "$exe" "$@"
