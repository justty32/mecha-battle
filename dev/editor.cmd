@echo off
rem 給使用者雙擊：經 dev\godot.ps1 開 Godot 編輯器（使用者層資料寫在 repo 內 .local\godot\）。agent 不得執行。
pwsh -NoProfile -File "%~dp0godot.ps1" --path "%~dp0..\game" -e
