#!/usr/bin/env bash
# 機器能判的硬規則，一次查完；verify.sh 會叫它，也可單獨跑。
# 用法：bash dev/check.sh [all|static|trace [--perturb]]   （預設 all）
#   static  不需 Godot，各規則同時跑：
#     lines   每支 .gd 最多 300 行              purity  game/sim 與 sim_clock.gd 的禁字
#     refs    只用 preload、不用 class_name      input   不用 InputMap
#     simdeps sim 不碰 autoload、addons          assets  game/ 無圖、字型、音檔、.import
#   trace   經 dev/godot.sh 跑基準軌跡、比 SHA256；--perturb 故意改速度，必須變紅。
# purity 的樣式與基準 SHA256 只有一份，在 wf/workflows/testing.md，這裡讀它；讀不到算失敗。
# 每個失敗一行：CHECK FAIL <規則> <檔>:<行> <怎麼辦>。末行 CHECK OK／CHECK RED。
# exit 0 全過、1 有失敗、2 用法錯、75 Godot 被佔用。
set -u
export LC_ALL=C.UTF-8
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$repo" || exit 2
doc=wf/workflows/testing.md
max=300
mode=${1:-all}
usage() { echo "用法：bash dev/check.sh [all|static|trace [--perturb]]"; exit 2; }
case "$mode $#" in 'all '[01] | 'static 1' | 'trace 1') ;; 'trace 2') [[ $2 == --perturb ]] || usage ;; *) usage ;; esac

bad() { echo "CHECK FAIL $1 $2 $3"; red=1; } # <規則> <檔:行> <怎麼辦>

# <規則> <怎麼辦> <PCRE> <檔...>：每個命中一行。grep 自己出錯（樣式壞、檔讀不到）也算失敗。
ban() {
  local rule=$1 todo=$2 re=$3 out rc file line text; shift 3
  (($#)) || return 0
  out=$(grep -HnP -e "$re" -- "$@" 2>&1); rc=$?
  ((rc < 2)) || { bad "$rule" "dev/check.sh:0" "grep 出錯，規則沒查完：${out//$'\n'/ }"; return; }
  ((rc == 0)) || return 0
  while IFS=: read -r file line text; do bad "$rule" "$file:$line" "$todo"; done <<<"$out"
}

# 只看程式碼：略過字串與註解裡的字。
code='^(?:[^#"'\'']|"(?:\\.|[^"\\])*"|'\''(?:\\.|[^'\''\\])*'\'')*?'

rule_lines() {
  local f n
  for f in "${own[@]}"; do
    n=$(grep -c '' -- "$f" 2>/dev/null) # 讀不到的檔由 refs 報； 末行沒換行也算一行，與 (Get-Content f).Count 相同
    ((n <= max)) || bad lines "$f:$((max + 1))" "共 $n 行，上限 $max：拆成兩支檔"
  done
}
rule_purity() {
  local re
  re=$(grep -oP -- "-Pattern '\K[^']+" "$doc" | sed 's/\\|/|/g')
  [[ -n $re && $re != *$'\n'* ]] || { bad purity "$doc:1" "要剛好一個 -Pattern '…'（硬規則樣式）：補回那一列"; return; }
  ban purity '模擬層不得用畫面、輸入、時間、亂數或 class_name：搬到 app 或 view，或由參數傳入' "$re" "${sim[@]}"
}
rule_refs() {
  ban refs '不用 class_name：刪掉，引用處改 const X = preload("res://…")' "$code\\bclass_name\\b" "${own[@]}"
  ban refs '不在執行時載入：改成檔頭 const X = preload("res://…")' "$code(?:(?<![\\w.])load\\s*\\(|\\bResourceLoader\\b)" "${shipped[@]}"
}
rule_input() {
  ban input '不用 InputMap：按鍵對照放 game/view/keymap.gd' "$code\\bInputMap\\b" "${own[@]}"
  ban input '不用 InputMap：刪掉 [input] 段，按鍵對照放 game/view/keymap.gd' '^\[input\]' game/project.godot
}
rule_simdeps() {
  local names
  ban simdeps 'sim 不用 addons：自己寫，或由外層傳入' 'res://addons/' "${sim[@]}"
  names=$(awk '/^\[/ { on = ($0 ~ /^\[autoload\]/); next } on && /^[A-Za-z_][A-Za-z0-9_]*=/ { sub(/=.*/, ""); print }' game/project.godot | paste -sd'|')
  [[ -z $names ]] || ban simdeps 'sim 不取用 autoload：由外層用參數傳入' "$code\\b(?:$names)\\b" "${sim[@]}"
}
rule_assets() {
  local f
  while IFS= read -r -d '' f; do
    bad assets "$f:1" 'game/ 不放圖、字型、音檔、.import：移走，圖形用程式畫'
  done < <(find game -path game/.godot -prune -o ! -type d -regextype posix-extended -iregex \
    '.*\.(png|jpe?g|webp|svg|bmp|tga|gif|ico|exr|hdr|dds|ktx2?|psd|ttf|otf|ttc|woff2?|fnt|font|wav|ogg|oga|mp3|flac|opus|aiff?|m4a|import)' -print0 | sort -z)
}

check_static() {
  local rule out rc f red=0 gd=() own=() shipped=() sim=() pids=() rules=(lines purity refs input simdeps assets)
  mapfile -d '' -t gd < <(find game -path game/.godot -prune -o ! -type d -name '*.gd' -print0 | sort -z)
  for f in "${gd[@]}"; do
    case $f in game/addons/*) continue ;; esac # 外來輪子不受行數、class_name 限制（decisions）
    own+=("$f")
    case $f in game/tests/* | game/tools/*) ;; *) shipped+=("$f") ;; esac # 測試與工具可以 load()
    case $f in game/sim/* | game/app/sim_clock.gd) sim+=("$f") ;; esac
  done
  # 沒掃到東西的綠燈不算：結構搬家時在這裡變紅。
  for f in game/sim/sim_world.gd game/app/sim_clock.gd game/project.godot "$doc"; do
    [[ -r $f ]] || bad scope "$f:1" '找不到這個檔：搬了家就改 dev/check.sh 的路徑'
  done
  ((red == 0)) || return 1

  out=$(mktemp -d) || return 1
  for rule in "${rules[@]}"; do
    (red=0; "rule_$rule"; exit $((red ? 10 : 0))) >"$out/$rule" 2>&1 &
    pids+=($!)
  done
  for rule in "${!rules[@]}"; do
    wait "${pids[rule]}"; rc=$?
    cat "$out/${rules[rule]}"
    case $rc in 0) ;; 10) red=1 ;; *) bad "${rules[rule]}" dev/check.sh:0 "這條規則沒跑完（exit=$rc）" ;; esac
  done
  rm -rf "$out"
  return "$red"
}

check_trace() { # [--perturb]
  local red=0 want got rc dir="$repo/.local/tmp/check" out log good line at
  want=$(grep -oP '`\K[0-9a-f]{64}(?=`)' "$doc")
  [[ ${#want} -eq 64 ]] || { bad trace "$doc:1" '要剛好一個基準 SHA256：補回那一行'; return 1; }
  mkdir -p "$dir"
  out="$dir/trace-$$.txt" log="$dir/trace-$$.log" good="$dir/trace-good.txt"
  timeout -k 5 "${VERIFY_TIMEOUT:-180}" bash dev/godot.sh --headless --path "$repo/game" \
    --script res://tools/trace.gd -- --out "$out" "$@" >"$log" 2>&1
  rc=$?
  if ((rc == 75)); then rm -f "$log"; echo 'GODOT BUSY'; return 75; fi
  if ((rc != 0)) || [[ ! -s $out ]] || grep -qE 'SCRIPT ERROR|Parse Error' "$log"; then
    bad trace "${log#"$repo"/}:1" "軌跡沒跑完（exit=$rc）：看這份 log"; return 1
  fi
  got=$(sha256sum <"$out"); got=${got%% *}
  if [[ $got == "$want" ]]; then
    mv -f "$out" "$good"; rm -f "$log"; return 0 # 留一份，下次變紅時指得出第一個不同的 tick
  fi
  line=1 at='沒有上次綠燈的軌跡可比，指不出 tick'
  if [[ -s $good ]]; then
    line=$(cmp -- "$good" "$out" 2>&1 | grep -oP '(line|行) ?\K\d+' | tail -1); line=${line:-1}
    at="第一個不同在 tick $(sed -n "${line}p" "$out" | cut -d' ' -f1)"
  fi
  bad trace "${out#"$repo"/}:$line" "模擬結果變了（sha256 ${got:0:12}…，要 ${want:0:12}…；$at）：改回來，不得重錄基準"
  return 1
}

rc=0
case $mode in
  static) check_static || rc=1 ;;
  trace) shift; check_trace "$@" || rc=$? ;;
  all) # 靜態的不等 Godot 鎖
    tracelog=$(mktemp) || exit 2
    check_trace >"$tracelog" & pid=$!
    check_static || rc=1
    wait "$pid"; t=$?
    cat "$tracelog"; rm -f "$tracelog"
    ((rc)) || rc=$t
    ;;
esac
((rc == 75)) && exit 75
((rc == 0)) && echo "CHECK OK $mode" || echo "CHECK RED $mode"
exit "$rc"
