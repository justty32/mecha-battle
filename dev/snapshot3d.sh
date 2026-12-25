#!/usr/bin/env bash
# Linux 的 3D 出圖入口：Godot 在 xvfb 裡用顯示卡畫，不開視窗。圖放 .local/snapshots3d/。
# 用法：bash dev/snapshot3d.sh game [--scenario=space|sea|squads|village]
#         現有遊戲，start／combat 兩個時點 × defs3d.gd 的每個鏡頭預設。
#       bash dev/snapshot3d.sh style <夾> [--front=-y|+y|+x|-x] [--cell-m=N]
#         載入夾裡每個 .glb，出 battle（persp55 對陣）、closeup、crowd40 三張，印每台的數字與幀時間。
#         --front：機體在 Blender 裡面向哪個軸，缺省 -y。--cell-m：一格幾公尺，缺省＝最高的一台縮成重型機高。
#         材質名稱以 team 開頭的，會換成陣營色。
# exit：0 成功；1 出圖或載入失敗；2 用法或夾不對；75 Godot 被佔用。
set -u
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
usage() { sed -n '3,9s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; exit 2; }
what=${1:-}; [[ $# -eq 0 ]] || shift
out="$repo/.local/snapshots3d"; tag=game; args=()
case $what in
  game)
    for a in "$@"; do
      case $a in
        --scenario=space|--scenario=sea|--scenario=squads|--scenario=village) tag="${a#*=}"; args+=("$a") ;;
        *) echo "不認得的引數：$a"; usage ;;
      esac
    done
    [[ $tag == game ]] && old=("$out"/{start,combat}-*.png) || old=("$out/$tag"-{start,combat}-*.png) ;;
  style)
    folder=${1:-}; [[ -n $folder ]] || usage; shift
    [[ -d $folder ]] || { echo "SNAPSHOT3D FAIL: 沒有這個夾：$folder"; exit 2; }
    folder=$(cd "$folder" && pwd)
    [[ -n $(find "$folder" -maxdepth 1 -iname '*.glb' -print -quit) ]] \
      || { echo "SNAPSHOT3D FAIL: 夾裡沒有 .glb：$folder"; exit 2; }
    for a in "$@"; do
      case $a in
        --front=[-+][xy]|--cell-m=[0-9]*) args+=("$a") ;;
        *) echo "不認得的引數：$a"; usage ;;
      esac
    done
    tag="style-${folder##*/}"; args+=("--folder=$folder"); old=("$out/$tag"-{battle,closeup,crowd40}.png) ;;
  *) usage ;;
esac
command -v xvfb-run >/dev/null || { echo 'SNAPSHOT3D FAIL: 沒有 xvfb-run（套件 xorg-server-xvfb）'; exit 1; }

log="$repo/.local/tmp/snapshot3d-$tag.log"
mkdir -p "$out" "$repo/.local/tmp"
rm -f -- "${old[@]}"   # 先清舊圖，失敗時不會把舊圖當新圖看
xvfb-run -a -s '-screen 0 1920x1080x24' timeout -k 5 420 env -u WAYLAND_DISPLAY bash "$repo/dev/godot.sh" \
  --display-driver x11 --audio-driver Dummy --disable-vsync --resolution 1920x1080 --path "$repo/game" \
  --script res://tools/style_preview.gd -- "$what" "--out=$out" "${args[@]}" >"$log" 2>&1 </dev/null
code=$?
[[ $code -ne 75 ]] || { echo 'GODOT BUSY'; exit 75; }
grep -E '^(SNAPSHOT3D|STYLE) ' "$log"
if [[ $code -ne 0 ]] || grep -qE '^(SCRIPT |USER )?ERROR|Parse Error' "$log"; then
  grep -m 3 -A 1 -E '^(SCRIPT |USER )?ERROR|Parse Error' "$log"
  echo "SNAPSHOT3D FAIL: exit=$code（見 $log）"; exit 1
fi
echo "SNAPSHOT3D OK ($tag) → $out"
