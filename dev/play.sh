#!/usr/bin/env bash
# Linux 開遊戲視窗（使用者用；agent 不得執行）。對應 Windows 的 dev/play*.cmd。
# 用法：bash dev/play.sh [2d] [space|sea|squads|village]   （不帶＝3D 預設場景；可併用，例：play.sh 2d squads）
set -u
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
args=()
for a in "$@"; do
  case $a in
    2d) args+=(--view=2d) ;;
    space|sea|squads|village) args+=("--scenario=$a") ;;
    *) echo "用法：bash dev/play.sh [2d] [space|sea|squads|village]"; exit 2 ;;
  esac
done
exec bash "$repo/dev/godot.sh" --path "$repo/game" -- "${args[@]}"
