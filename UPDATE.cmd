@echo off
rem Run after a game update (or any time): detects a new game build, adopts the new vanilla cache,
rem and rebuilds + reinstalls the mod only if it is needed. If the mod no longer fits the new build it
rem says exactly what broke and leaves the game vanilla.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Build.ps1" -Action Auto
pause
