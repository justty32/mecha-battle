@echo off
pwsh -NoProfile -File "%~dp0godot.ps1" --path "%~dp0..\game" -- --scenario=village
