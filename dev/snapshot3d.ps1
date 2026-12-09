# 3D 截圖入口（與 dev/snapshot.ps1 對等）；Godot 一律經 godot.ps1，輸出 .local/snapshots3d/。
# 用法：pwsh -NoProfile -File dev/snapshot3d.ps1 [-Method window|movie|wsl|wire] [-WaitFrames 8]
# 本輪授權狀態（見 wf/WAIT_USER.md「3D 畫面驗收方式」）：
# - window／movie／wsl：未獲使用者授權 → 在啟動 Godot 之前印 NOT AUTHORIZED，exit 2。
# - wire（D4 線框）：本輪不做 → 印 NOT IMPLEMENTED，exit 3。
# 授權後只改 $authorized 一處；window 以外的方法另需在 snapshot3d.gd 的存圖函式補實作。
param(
    [ValidateSet('window', 'movie', 'wsl', 'wire')]
    [string]$Method = 'window',
    [int]$WaitFrames = 8,
    [int]$TimeoutSec = 180
)
$ErrorActionPreference = 'Stop'
$authorized = @()

if ($Method -eq 'wire') {
    Write-Output 'NOT IMPLEMENTED: -Method wire（D4 線框快照本輪不做，見 3D 計畫）'
    exit 3
}
if ($authorized -notcontains $Method) {
    Write-Output "NOT AUTHORIZED: -Method $Method 需使用者授權（開視窗／下載），見 wf/WAIT_USER.md"
    exit 2
}
if ($Method -ne 'window') {
    Write-Output "NOT IMPLEMENTED: -Method $Method"
    exit 3
}

$repo = Split-Path -Parent $PSScriptRoot
$tmp = Join-Path $repo '.local\tmp\snapshot3d'
$output = Join-Path $repo '.local\snapshots3d'
$wrapper = Join-Path $PSScriptRoot 'godot.ps1'
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
New-Item -ItemType Directory -Force -Path $output | Out-Null

function Get-ProcessTreeIds([int]$rootId) {
    $all = Get-CimInstance Win32_Process | Select-Object ProcessId, ParentProcessId
    $ids = [System.Collections.Generic.List[int]]::new()
    $queue = [System.Collections.Generic.Queue[int]]::new()
    $queue.Enqueue($rootId)
    while ($queue.Count -gt 0) {
        $cur = $queue.Dequeue()
        $ids.Add($cur)
        foreach ($c in $all | Where-Object ParentProcessId -eq $cur) { $queue.Enqueue([int]$c.ProcessId) }
    }
    return $ids
}

try {
    $log = Join-Path $tmp 'snapshot3d.log'
    $err = Join-Path $tmp 'snapshot3d.err.log'
    # window 法：不加 --headless（會開視窗）；路徑加引號保護空白，--out 與絕對路徑分開。
    $argList = @('-NoProfile', '-File', ('"{0}"' -f $wrapper),
        '--path', ('"{0}"' -f (Join-Path $repo 'game')), '--script', 'res://tools/snapshot3d.gd',
        '--', '--out', ('"{0}"' -f $output), "--method=$Method", "--wait-frames=$WaitFrames")
    $p = Start-Process -FilePath 'pwsh' -ArgumentList $argList -WindowStyle Hidden -PassThru `
        -RedirectStandardOutput $log -RedirectStandardError $err
    $null = $p.Handle
    $timedOut = -not $p.WaitForExit($TimeoutSec * 1000)
    if ($timedOut) {
        [int[]]$tree = @(Get-ProcessTreeIds $p.Id)
        [array]::Reverse($tree)
        foreach ($id in $tree) { Stop-Process -Id $id -Force -ErrorAction SilentlyContinue }
        Write-Output "SNAPSHOT3D FAIL: 逾時 $TimeoutSec 秒（見 $log）；請領導檢查殘鎖"
        exit 1
    }
    if (Test-Path -LiteralPath $err) {
        $stderr = Get-Content -LiteralPath $err -Raw -Encoding utf8
        if ($null -ne $stderr) { Add-Content -LiteralPath $log -Value $stderr -Encoding utf8 }
    }
    $text = Get-Content -LiteralPath $log -Raw -Encoding utf8
    if ($null -eq $text) { $text = '' }
    if ($p.ExitCode -eq 75) { Write-Output 'GODOT BUSY'; exit 75 }
    ($text -split "`r?`n") | Where-Object { $_ -match '^SNAPSHOT3D ' } | Write-Output
    if ($text -match 'SCRIPT ERROR|Parse Error') { Write-Output "SNAPSHOT3D FAIL: 輸出含 SCRIPT ERROR（見 $log）"; exit 1 }
    if ($p.ExitCode -ne 0) { Write-Output "SNAPSHOT3D FAIL: exit=$($p.ExitCode)（見 $log）"; exit 1 }
    Write-Output "SNAPSHOT3D OK ($Method)"
    exit 0
} catch {
    Write-Output "SNAPSHOT3D FAIL: $($_.Exception.Message)"
    exit 1
}
