# Removes Shuffle% from the game: puts the original script cache back and removes only the Script\ShufflePercent folder.
# Your Shuffle% save data (settings, playlists, run history) is not touched.
$ErrorActionPreference = 'Stop'
$rel    = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
. "$PSScriptRoot\Common.ps1"
$game   = Find-Game $rel
$script = "$game\VHOLUME\Script"
$bin    = "$game\VHOLUME\Binaries\Win64"
if (Get-Process 'VHOLUME-Win64-Shipping' -ErrorAction SilentlyContinue) { throw 'VHOLUME is running. Close it first.' }
# Only what this mod added; other mods' folders are left alone.
if (Test-Path "$script\ShufflePercent") { Remove-Item "$script\ShufflePercent" -Recurse -Force; Write-Host 'Removed Script\ShufflePercent' }
$stock = "$rel\stock\PrecompiledScript.Cache"
if (Test-Path $stock) {
    # If the live file is neither the original nor our merged one, someone else changed it: keep a copy before replacing.
    $live = "$script\PrecompiledScript.Cache"
    $st = Get-Content "$rel\stock\state.json" -Raw | ConvertFrom-Json
    $h = (Get-FileHash $live -Algorithm SHA256).Hash
    if ($h -ne $st.stockSha -and $h -ne $st.mergedSha) {
        $d = "$rel\backup\" + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-before-restore'
        New-Item -ItemType Directory -Force $d | Out-Null; Copy-Item $live $d -Force
        Write-Host "The script cache had been changed by something else; a copy was saved to $d"
    }
    Copy-Item $stock "$script\PrecompiledScript.Cache" -Force
    $s = Get-Content "$rel\stock\state.json" -Raw | ConvertFrom-Json
    $s.mergedSha = ''; $s.installedBuildId = ''; $s | ConvertTo-Json | Set-Content "$rel\stock\state.json" -Encoding UTF8
    Write-Host 'Original script cache restored.'
}
else {
    Write-Host 'No saved original found. In Steam: right-click VHOLUME > Properties > Installed Files > Verify integrity of game files.'
}
if ((Test-Path "$rel\stock\created-appid.flag") -and (Test-Path "$bin\steam_appid.txt")) {
    Remove-Item "$bin\steam_appid.txt", "$rel\stock\created-appid.flag" -Force
}
Write-Host 'Done.'
