#!/usr/bin/env bash
# Linux 的驗證入口，判定與 dev/verify.ps1 相同：正常跑與破壞跑（--sabotage）各一次。
# 用法：bash dev/verify.sh [all|sim|view|view3d]   （逾時秒數用 VERIFY_TIMEOUT 改，預設 180）
# 失敗條件：正常跑 exit≠0、逾時、或輸出含 SCRIPT ERROR／Parse Error；破壞跑 exit＝0 或沒有 FAIL T 行。
# 另外先跑 dev/check.sh static（硬規則，不到 1 秒），all／sim 最後再跑 dev/check.sh trace（基準軌跡）；
# 過了不多印字，沒過印它的 CHECK FAIL 行並算失敗。
# view／view3d 只跑正常跑。log 在 .local/tmp/verify-{normal,sabotage}.log。
# 末行 VERIFY OK 或 VERIFY FAIL: <原因>，exit 0／1；Godot 被佔用 exit 75。
set -u
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
scope=${1:-all}
limit=${VERIFY_TIMEOUT:-180}
tmp="$repo/.local/tmp"
case $scope in all|sim|view|view3d) ;; *) echo "用法：bash dev/verify.sh [all|sim|view|view3d]"; exit 2 ;; esac
mkdir -p "$tmp"

fail() { wait; echo "VERIFY FAIL: $1"; exit 1; } # 先等同時跑的收完，不留行程
run() { # <名稱> [額外引數...]；設 log、code
  log="$tmp/verify-$1.log"; shift
  timeout -k 5 "$limit" bash "$repo/dev/godot.sh" --headless --path "$repo/game" \
    --script res://tests/verify.gd -- "--scope=$scope" "$@" >"$log" 2>&1
  code=$?
  [[ $code -ne 75 ]] || { echo 'GODOT BUSY'; exit 75; }
  [[ $code -ne 124 && $code -ne 137 ]] || fail "逾時 $limit 秒（見 $log）"
}
check() { # <static|trace>；過了安靜，沒過只印 CHECK FAIL 行
  local out rc
  out=$(VERIFY_TIMEOUT=$limit bash "$repo/dev/check.sh" "$1"); rc=$?
  [[ $rc -ne 75 ]] || { echo 'GODOT BUSY'; exit 75; }
  [[ $rc -eq 0 ]] || grep '^CHECK FAIL' <<<"$out"
  return "$rc"
}

check static; static=$? # 先印出來，測試照跑，最後才判失敗
# 三段互不相干，各走一條道同時跑；下面依序收結果，印出來的順序不變。
case $scope in view|view3d) ;; *)
  (export GODOT_LANE=sabotage; run sabotage --sabotage; exit "$code") >"$tmp/verify-sabotage.out" & sabotage=$!
  (export GODOT_LANE=trace; check trace) >"$tmp/verify-trace.out" & trace=$! ;;
esac
export GODOT_LANE=verify # 出圖、試玩佔著平常那條道時不必等
run normal
grep -E '^(PASS|FAIL|SKIP) T' "$log"
! grep -qE 'SCRIPT ERROR|Parse Error' "$log" || fail "正常跑輸出含 SCRIPT ERROR／Parse Error（見 $log）"
[[ $code -eq 0 ]] || fail "正常跑 exit=$code（見 $log）"
grep -q '^PASS T' "$log" || fail "正常跑沒有任何 PASS 行（見 $log）"
[[ $static -eq 0 ]] || fail '硬規則沒過（見上面 CHECK FAIL 行；單獨跑 bash dev/check.sh static）'
case $scope in view|view3d) echo "VERIFY OK ($scope)"; exit 0 ;; esac

wait "$sabotage"; code=$? log="$tmp/verify-sabotage.log"
if [[ -s $tmp/verify-sabotage.out ]]; then command cat "$tmp/verify-sabotage.out"; wait; exit "$code"; fi # 逾時或被佔用
n=$(grep -c '^FAIL T' "$log")
echo "破壞跑 exit=$code，FAIL 行 $n 條"
[[ $code -ne 0 && $n -gt 0 ]] || fail "破壞跑沒有變紅（見 $log）"
wait "$trace"; code=$?
command cat "$tmp/verify-trace.out"
[[ $code -ne 75 ]] || exit 75
[[ $code -eq 0 ]] || fail '基準軌跡變了（單獨跑 bash dev/check.sh trace）'
echo 'VERIFY OK'
