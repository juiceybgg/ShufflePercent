@echo off
rem Builds Shuffle% with the game's own compiler, merges it into the vanilla cache and installs it.
rem Close VHOLUME first. Safe to re-run any time; RESTORE.cmd puts the stock game back.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Build.ps1" -Action Install
pause
