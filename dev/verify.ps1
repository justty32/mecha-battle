# 驗證入口：經 dev/godot.ps1 跑 game/tests/verify.gd 正常與破壞（--sabotage）各一次。
# 用法：pwsh -NoProfile -File dev/verify.ps1 [-Scope all|sim|view|view3d]
# - scope=view／view3d 只跑正常跑（破壞只影響 sim 案例），成功末行印 VERIFY OK (view)。
# - 失敗條件：正常跑 exit≠0、或輸出含 SCRIPT ERROR／Parse Error；破壞跑 exit＝0、或沒有任何 FAIL T 行；
#   任一跑超過逾時（腳本內執行期錯誤會讓 Godot 不退出）也算失敗，只終止本腳本自己起的行程樹。
# - godot.ps1 回 75（GODOT BUSY）時原樣回 75。
# - log：.local/tmp/verify-normal.log、.local/tmp/verify-sabotage.log（stdout 後接 stderr）。
# 最後一行印 VERIFY OK 或 VERIFY FAIL: <原因>，exit 0／1。
param(
    [ValidateSet('all', 'sim', 'view', 'view3d')]
    [string]$Scope = 'all',
    [int]$TimeoutSec = 180
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$tmp = Join-Path $repo '.local\tmp'
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
$wrapper = Join-Path $PSScriptRoot 'godot.ps1'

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

function Invoke-GodotRun([string]$name, [string[]]$userArgs) {
    $log = Join-Path $tmp "verify-$name.log"
    $err = Join-Path $tmp "verify-$name.err.log"
    $argList = @('-NoProfile', '-File', $wrapper, '--headless', '--path', (Join-Path $repo 'game'),
        '--script', 'res://tests/verify.gd', '--') + $userArgs
    $p = Start-Process -FilePath 'pwsh' -ArgumentList $argList -NoNewWindow -PassThru `
        -RedirectStandardOutput $log -RedirectStandardError $err
    $null = $p.Handle
    $timedOut = -not $p.WaitForExit($TimeoutSec * 1000)
    if ($timedOut) {
        $tree = Get-ProcessTreeIds $p.Id
        [array]::Reverse($tree)
        foreach ($id in $tree) { Stop-Process -Id $id -Force -ErrorAction SilentlyContinue }
        $lockOwner = Join-Path $repo '.local\locks\godot.lock\owner'
        if ((Test-Path -LiteralPath $lockOwner) -and ((Get-Content -LiteralPath $lockOwner -Raw) -match "pid=$($p.Id) ")) {
            Remove-Item -LiteralPath (Split-Path $lockOwner) -Recurse -Force
        }
    }
    if (Test-Path -LiteralPath $err) {
        Add-Content -LiteralPath $log -Value (Get-Content -LiteralPath $err -Raw -Encoding utf8) -Encoding utf8
    }
    $text = if (Test-Path -LiteralPath $log) { Get-Content -LiteralPath $log -Raw -Encoding utf8 } else { '' }
    if ($null -eq $text) { $text = '' }
    return [pscustomobject]@{
        Name = $name; Code = $(if ($timedOut) { -999 } else { $p.ExitCode }); TimedOut = $timedOut; Text = $text; Log = $log
    }
}

function Stop-Verify([string]$reason, [int]$code = 1) {
    if ($code -eq 0) { Write-Output $reason } else { Write-Output "VERIFY FAIL: $reason" }
    exit $code
}

$scopeArg = "--scope=$Scope"
$normal = Invoke-GodotRun 'normal' @($scopeArg)
if ($normal.Code -eq 75) { Write-Output 'GODOT BUSY'; exit 75 }
($normal.Text -split "`r?`n") | Where-Object { $_ -match '^(PASS|FAIL|SKIP) T' } | Write-Output
if ($normal.TimedOut) { Stop-Verify "正常跑逾時 $TimeoutSec 秒（見 $($normal.Log)）" }
if ($normal.Text -match 'SCRIPT ERROR|Parse Error') { Stop-Verify "正常跑輸出含 SCRIPT ERROR／Parse Error（見 $($normal.Log)）" }
if ($normal.Code -ne 0) { Stop-Verify "正常跑 exit=$($normal.Code)（見 $($normal.Log)）" }

if ($Scope -eq 'view') { Stop-Verify 'VERIFY OK (view)' 0 }
if ($Scope -eq 'view3d') { Stop-Verify 'VERIFY OK (view3d)' 0 }

$sab = Invoke-GodotRun 'sabotage' @($scopeArg, '--sabotage')
if ($sab.Code -eq 75) { Write-Output 'GODOT BUSY'; exit 75 }
if ($sab.TimedOut) { Stop-Verify "破壞跑逾時 $TimeoutSec 秒（見 $($sab.Log)）" }
$sabFails = @(($sab.Text -split "`r?`n") | Where-Object { $_ -match '^FAIL T' })
Write-Output "破壞跑 exit=$($sab.Code)，FAIL 行 $($sabFails.Count) 條"
if ($sab.Code -eq 0 -or $sabFails.Count -eq 0) { Stop-Verify "破壞跑沒有變紅（exit=$($sab.Code)、FAIL 行 $($sabFails.Count) 條；見 $($sab.Log)）" }

Stop-Verify 'VERIFY OK' 0
