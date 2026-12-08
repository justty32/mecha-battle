# headless 快照入口；Godot 一律經 godot.ps1，保留環境重導向與行程鎖。
# 用法：pwsh -NoProfile -File dev/snapshot.ps1 [-Source fixture|sim]
# 沿用 verify.ps1：逾時終止自己的行程樹，exit 或 SCRIPT ERROR／Parse Error 判失敗。
# 不碰鎖目錄；逾時留下的鎖由實作領導確認 owner 行程已結束後處理。
param(
    [ValidateSet('fixture', 'sim')]
    [string]$Source = 'fixture',
    [int]$TimeoutSec = 180
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$tmp = Join-Path $repo '.local\tmp\L2'
$output = Join-Path $repo '.local\snapshots'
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

function Invoke-Snapshot {
    $log = Join-Path $tmp 'snapshot.log'
    $err = Join-Path $tmp 'snapshot.err.log'
    # Start-Process 會串接 ArgumentList；路徑加引號保護空白，--out 與絕對路徑必須分開。
    $argList = @('-NoProfile', '-File', ('"{0}"' -f $wrapper), '--headless',
        '--path', ('"{0}"' -f (Join-Path $repo 'game')), '--script', 'res://tools/snapshot.gd',
        '--', '--out', ('"{0}"' -f $output), "--source=$Source")
    $p = Start-Process -FilePath 'pwsh' -ArgumentList $argList -WindowStyle Hidden -PassThru `
        -RedirectStandardOutput $log -RedirectStandardError $err
    $null = $p.Handle
    $timedOut = -not $p.WaitForExit($TimeoutSec * 1000)
    if ($timedOut) {
        [int[]]$tree = @(Get-ProcessTreeIds $p.Id)
        [array]::Reverse($tree)
        foreach ($id in $tree) { Stop-Process -Id $id -Force -ErrorAction SilentlyContinue }
    }
    if (Test-Path -LiteralPath $err) {
        $stderr = Get-Content -LiteralPath $err -Raw -Encoding utf8
        if ($null -ne $stderr) { Add-Content -LiteralPath $log -Value $stderr -Encoding utf8 }
    }
    $text = if (Test-Path -LiteralPath $log) { Get-Content -LiteralPath $log -Raw -Encoding utf8 } else { '' }
    if ($null -eq $text) { $text = '' }
    return [pscustomobject]@{
        Code = $(if ($timedOut) { -999 } else { $p.ExitCode }); TimedOut = $timedOut; Text = $text; Log = $log
    }
}

try {
    $result = Invoke-Snapshot
    if ($result.Code -eq 75) { Write-Output 'GODOT BUSY'; exit 75 }
    ($result.Text -split "`r?`n") | Where-Object { $_ -match '^SNAPSHOT ' } | Write-Output
    if ($result.TimedOut) {
        Write-Output "SNAPSHOT FAIL: 逾時 $TimeoutSec 秒（見 $($result.Log)）；請領導檢查殘鎖"
        exit 1
    }
    if ($result.Text -match 'SCRIPT ERROR|Parse Error') {
        Write-Output "SNAPSHOT FAIL: 輸出含 SCRIPT ERROR／Parse Error（見 $($result.Log)）"
        exit 1
    }
    if ($result.Code -ne 0) {
        Write-Output "SNAPSHOT FAIL: exit=$($result.Code)（見 $($result.Log)）"
        exit 1
    }
    Write-Output "SNAPSHOT OK ($Source)"
    exit 0
} catch {
    Write-Output "SNAPSHOT FAIL: $($_.Exception.Message)"
    exit 1
}
