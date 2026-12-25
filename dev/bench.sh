#!/usr/bin/env bash
# 量測入口（Linux）：多大的戰役撐得住。不開視窗。結果印在畫面並存 .local/tmp/bench/<模式>.log。
# 用法：bash dev/bench.sh <verify|tick|sub|path|select|spike|3d>
#   3d 要 xvfb-run 與顯示卡。全部很久（tick 約十幾分鐘），重活請包在排隊／限額工具裡跑。
# 每一格一個 Godot 行程並有時間上限：超過印「太慢，已停」，已印出的數字照樣留著。
# 環境變數：BENCH_NS、BENCH_MAPS（空白分隔）改要量的格子；BENCH_CAP＝每輪量測秒數。
# exit：0 成功（太慢不算失敗）；1 有行程出錯或 verify 不符；2 用法錯。
set -u
export LC_ALL=C.UTF-8
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
mode=${1:-}
case $mode in verify|tick|sub|path|select|spike|3d) ;; *) sed -n '2,7s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; exit 2 ;; esac
read -ra ns <<<"${BENCH_NS:-40 150 600 2000}"
read -ra maps <<<"${BENCH_MAPS:-48x32 128x96 256x192}"
dir="$repo/.local/tmp/bench"; mkdir -p "$dir"
log="$dir/$mode.log"; : >"$log"
red=0

say() { echo "$*" | tee -a "$log"; }
run() { # <整個行程的秒數上限> <標籤> <godot 引數...>
  local limit=$1 label=$2 out code; shift 2
  say "BENCH CELL $label load=$(cat /proc/loadavg)"
  out="$dir/$mode.out"
  GODOT_LOCK_WAIT=900 timeout -k 5 "$limit" bash "$repo/dev/godot.sh" "$@" >"$out" 2>&1 </dev/null
  code=$?
  grep '^BENCH ' "$out" | tee -a "$log"
  if grep -qE 'SCRIPT ERROR|Parse Error' "$out"; then
    grep -m 3 -A 2 -E 'SCRIPT ERROR|Parse Error' "$out" | tee -a "$log"; say "BENCH FAIL $label：腳本錯誤"; red=1
  elif ((code == 124 || code == 137)); then say "BENCH $label 太慢，已停（行程超過 ${limit} 秒）"
  elif ((code != 0)); then say "BENCH FAIL $label exit=$code（見 $out）"; red=1
  fi
}
sim() { run "$1" "$2" --headless --path "$repo/game" --script res://tools/bench.gd -- "$mode" "${@:3}"; }

case $mode in
  tick) for m in "${maps[@]}"; do for n in "${ns[@]}"; do
      sim 400 "n=$n map=$m" "--n=$n" "--map=$m" "--cap=${BENCH_CAP:-12}"
    done; done ;;
  sub) for m in "${maps[@]}"; do for n in "${ns[@]}"; do
      sim 200 "n=$n map=$m" "--n=$n" "--map=$m" "--cap=${BENCH_CAP:-12}" --ticks=30
    done; done ;;
  verify) for m in "${maps[@]}"; do for n in "${ns[@]}"; do
      sim 300 "n=$n map=$m" "--n=$n" "--map=$m" "--cap=${BENCH_CAP:-8}" --ticks=20 "${@:2}"
    done; done ;;
  path) for m in "${maps[@]}"; do sim 200 "map=$m" "--map=$m" "--cap=${BENCH_CAP:-10}"; done ;;
  select) for m in "${maps[@]}"; do for n in 20 75 150 300 600 1000; do
      sim 150 "selected=$n map=$m" "--n=$n" "--map=$m" "--cap=${BENCH_CAP:-20}"
    done; done ;;
  spike) for m in "${maps[@]}"; do for n in "${ns[@]}"; do
      sim 250 "n=$n map=$m" "--n=$n" "--map=$m" "--cap=${BENCH_CAP:-8}"
    done; done ;;
  3d)
    command -v xvfb-run >/dev/null || { say 'BENCH FAIL 沒有 xvfb-run'; exit 1; }
    say "BENCH CELL 3d load=$(cat /proc/loadavg)"
    xvfb-run -a -s '-screen 0 1920x1080x24' timeout -k 5 600 env -u WAYLAND_DISPLAY GODOT_LOCK_WAIT=900 bash "$repo/dev/godot.sh" \
      --display-driver x11 --audio-driver Dummy --disable-vsync --resolution 1920x1080 --path "$repo/game" \
      --script res://tools/bench3d.gd >"$dir/3d.out" 2>&1 </dev/null
    code=$?
    grep '^BENCH ' "$dir/3d.out" | tee -a "$log"
    if ((code != 0)) || grep -qE 'SCRIPT ERROR|Parse Error' "$dir/3d.out"; then say "BENCH FAIL 3d exit=$code（見 $dir/3d.out）"; red=1; fi ;;
esac
say "BENCH DONE $mode load=$(cat /proc/loadavg)"
exit "$red"
