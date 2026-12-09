#!/usr/bin/env bash
# dev/wf-lint.sh — 用「真的 Python」對 repo 根跑 wf-lint；不改 wf/tools/ 的判定邏輯。
# 用法：bash dev/wf-lint.sh [--strict] [--quiet]
# 為什麼要包：本機 python3 可能是 Windows 商店空殼（一執行只印「Python was not found」）。
# wf-lint.sh 只用 command -v 判斷有沒有 Python，會誤判為有，錨點／BIGLIST／資料檔三項檢查
# 實際沒跑卻顯示 0。本腳本先找一個真的能跑的 Python 3，在 .local/tmp/pyshim/ 放一個把
# python3 轉給它的小腳本、前置到 PATH 再跑；並關掉 .pyc 產生，免得 wf/tools/ 長出 __pycache__。
set -u
repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo" || exit 2

py=""
for c in python3 python py; do
  command -v "$c" >/dev/null 2>&1 || continue
  if "$c" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 8) else 1)' >/dev/null 2>&1; then
    py=$(command -v "$c"); break
  fi
done
[[ -n $py ]] || { echo "FATAL 找不到能執行的 Python 3：wf-lint 的錨點／BIGLIST／資料檔檢查會沒跑" >&2; exit 2; }

shim="$repo/.local/tmp/pyshim"
mkdir -p "$shim"
printf '#!/usr/bin/env bash\nexec "%s" "$@"\n' "$py" > "$shim/python3"
chmod +x "$shim/python3"
echo "INFO python3 -> $py"

export PYTHONDONTWRITEBYTECODE=1
PATH="$shim:$PATH" exec bash wf/tools/wf-lint.sh "$@" .
