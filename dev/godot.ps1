# 唯一的 Godot 啟動包裝。所有 Godot 指令都經這支，不直接呼叫執行檔。
# 1. 只在本行程內把 APPDATA／LOCALAPPDATA（與 TEMP／TMP）指到 repo 內 .local/godot/，
#    讓 Godot 的使用者層資料、快取、log 不寫到 repo 外。不改任何全域設定。
# 2. 以 .local/locks/godot.lock（mkdir 鎖）保證全機同時最多 1 個經本包裝的 Godot 行程；
#    被佔就最多等 120 秒，仍被佔印 GODOT BUSY 並 exit 75。結束時（含錯誤）只刪自己的鎖。
# 3. 呼叫 repo 根的 console 執行檔，引數原樣轉交，回傳其 exit code。
# 用法：pwsh -NoProfile -File dev/godot.ps1 <Godot 引數...>
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $repo 'Godot_v4.7.2-stable_win64_console.exe'
$godotHome = Join-Path $repo '.local\godot'
$lockRoot = Join-Path $repo '.local\locks'
$lock = Join-Path $lockRoot 'godot.lock'
$waitSeconds = 120

if (-not (Test-Path -LiteralPath $exe)) {
    Write-Output "GODOT EXE MISSING: $exe"
    exit 2
}

$dirs = @{
    APPDATA      = Join-Path $godotHome 'appdata'
    LOCALAPPDATA = Join-Path $godotHome 'localappdata'
    TEMP         = Join-Path $godotHome 'temp'
}
foreach ($d in $dirs.Values) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
New-Item -ItemType Directory -Force -Path $lockRoot | Out-Null

# 取鎖：New-Item -ItemType Directory 在目錄已存在時丟例外（原子）。
$acquired = $false
$deadline = (Get-Date).AddSeconds($waitSeconds)
while (-not $acquired) {
    try {
        New-Item -ItemType Directory -Path $lock -ErrorAction Stop | Out-Null
        $acquired = $true
    } catch {
        if ((Get-Date) -ge $deadline) {
            Write-Output 'GODOT BUSY'
            $ownerFile = Join-Path $lock 'owner'
            if (Test-Path -LiteralPath $ownerFile) { Get-Content -LiteralPath $ownerFile | Write-Output }
            exit 75
        }
        Start-Sleep -Seconds 1
    }
}
$caller = (Get-CimInstance Win32_Process -Filter "ProcessId=$PID" -ErrorAction SilentlyContinue).ParentProcessId
$ownerLine = "pid=$PID parent=$caller time=$(Get-Date -Format o) args=$($args -join ' ')"
Set-Content -LiteralPath (Join-Path $lock 'owner') -Value $ownerLine -Encoding utf8

$code = 1
try {
    $env:APPDATA = $dirs.APPDATA
    $env:LOCALAPPDATA = $dirs.LOCALAPPDATA
    $env:TEMP = $dirs.TEMP
    $env:TMP = $dirs.TEMP
    & $exe @args
    $code = $LASTEXITCODE
} finally {
    $ownerFile = Join-Path $lock 'owner'
    if ((Test-Path -LiteralPath $ownerFile) -and ((Get-Content -LiteralPath $ownerFile -Raw) -match "pid=$PID ")) {
        Remove-Item -LiteralPath $lock -Recurse -Force
    }
}
exit $code
