# repo 外寫入稽核：對 %APPDATA%\Godot、%LOCALAPPDATA%\Godot 遞迴列「路徑、大小、mtime」。
# 對 repo 外只讀（只列檔名與屬性，不讀內容）；快照寫 .local/tmp/L0/audit-<名稱>.csv。
# 用法：
#   pwsh -NoProfile -File dev/audit-outside.ps1 -Snapshot A
#   pwsh -NoProfile -File dev/audit-outside.ps1 -Compare A,B   # 印出新增／刪除／變動，無差異印 NO DIFF
param(
    [string]$Snapshot,
    [string[]]$Compare
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$outDir = Join-Path $repo '.local\tmp\L0'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

function Get-AuditCsvPath([string]$name) { Join-Path $outDir "audit-$name.csv" }

if ($Snapshot) {
    $roots = @(
        [System.Environment]::GetFolderPath('ApplicationData'),
        [System.Environment]::GetFolderPath('LocalApplicationData')
    ) | ForEach-Object { Join-Path $_ 'Godot' }
    $rows = foreach ($r in $roots) {
        if (Test-Path -LiteralPath $r) {
            Get-ChildItem -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue | ForEach-Object {
                [pscustomobject]@{
                    Path   = $_.FullName
                    Size   = $(if ($_.PSIsContainer) { -1 } else { $_.Length })
                    MTime  = $_.LastWriteTimeUtc.ToString('o')
                }
            }
        }
    }
    $csv = Get-AuditCsvPath $Snapshot
    @($rows) | Sort-Object Path | Export-Csv -LiteralPath $csv -Encoding utf8
    Write-Output "SNAPSHOT $Snapshot rows=$(@($rows).Count) -> $csv"
    exit 0
}

if ($Compare) {
    $Compare = @($Compare | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
    if ($Compare.Count -ne 2) { Write-Output 'need -Compare A,B'; exit 2 }
    $a = @{}; Import-Csv -LiteralPath (Get-AuditCsvPath $Compare[0]) | ForEach-Object { $a[$_.Path] = $_ }
    $b = @{}; Import-Csv -LiteralPath (Get-AuditCsvPath $Compare[1]) | ForEach-Object { $b[$_.Path] = $_ }
    $diff = @()
    foreach ($k in $b.Keys) {
        if (-not $a.ContainsKey($k)) { $diff += "ADDED   $k" }
        elseif ($a[$k].MTime -ne $b[$k].MTime -or $a[$k].Size -ne $b[$k].Size) {
            $diff += "CHANGED $k (size $($a[$k].Size)->$($b[$k].Size), mtime $($a[$k].MTime)->$($b[$k].MTime))"
        }
    }
    foreach ($k in $a.Keys) { if (-not $b.ContainsKey($k)) { $diff += "REMOVED $k" } }
    if ($diff.Count -eq 0) { Write-Output 'NO DIFF'; exit 0 }
    $diff | Sort-Object | Write-Output
    exit 1
}

Write-Output 'usage: -Snapshot <name> | -Compare <a>,<b>'
exit 2
