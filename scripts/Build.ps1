# Shuffle% build / install / update-check.
#   Install : compile with the game's own compiler, merge into the stock cache, install.
#   Check   : same, but nothing is installed (the game is left exactly as it was) - use after a game update.
#   Auto    : Install only if the game updated or the mod is missing; otherwise says "up to date".
# The stock (vanilla) cache is kept in release\stock. A new game build is detected by the stock cache changing
# (Steam replaces it) and the Steam build id; the new file becomes the new stock automatically.
param([ValidateSet('Install', 'Check', 'Auto')][string]$Action = 'Install', [switch]$StartGame)
$ErrorActionPreference = 'Stop'
$rel       = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
. "$PSScriptRoot\Common.ps1"
$game      = Find-Game $rel
$steamapps = Split-Path (Split-Path $game)
$script    = "$game\VHOLUME\Script"
$bin       = "$game\VHOLUME\Binaries\Win64"
$exe       = "$bin\VHOLUME-Win64-Shipping.exe"
$live      = "$script\PrecompiledScript.Cache"
$build     = "$rel\build"
$stockDir  = "$rel\stock"
$stock     = "$stockDir\PrecompiledScript.Cache"
$stateFile = "$stockDir\state.json"
New-Item -ItemType Directory -Force $build, $stockDir | Out-Null
Start-Transcript -Path "$build\build-log.txt" | Out-Null

# Only ever touch what this installer adds to Script\: the ShufflePercent folder and the stand-in files listed in stubs\.
# Other mods' folders and files are never moved or deleted.
$stubRoot  = "$rel\stubs\"
$stubFiles = @(Get-ChildItem $stubRoot -Recurse -File | ForEach-Object { $_.FullName.Substring($stubRoot.Length) })
function Clear-Staged {
    Remove-Item "$script\ShufflePercent" -Recurse -Force -ErrorAction SilentlyContinue
    foreach ($f in $stubFiles) { Remove-Item "$script\$f" -Force -ErrorAction SilentlyContinue }
    foreach ($d in (Get-ChildItem $stubRoot -Directory -Recurse | Sort-Object { $_.FullName.Length } -Descending)) {
        $t = "$script\" + $d.FullName.Substring($stubRoot.Length)
        if ((Test-Path $t) -and -not (Get-ChildItem $t -Force)) { Remove-Item $t -Force }
    }
}

# Anything of someone else's that we might ever replace is copied to core\backup\ first.
function Backup-File([string]$Path, [string]$Why) {
    $d = "$rel\backup\" + (Get-Date -Format 'yyyyMMdd-HHmmss') + "-$Why"
    New-Item -ItemType Directory -Force $d | Out-Null
    Copy-Item $Path $d -Force
    Write-Host "Backed up $(Split-Path $Path -Leaf) to $d"
}
function Sha($p) { (Get-FileHash $p -Algorithm SHA256).Hash }
function Get-BuildId {
    $acf = "$steamapps\appmanifest_4131730.acf"
    if (Test-Path $acf) { $m = [regex]::Match((Get-Content $acf -Raw), '"buildid"\s+"(\d+)"'); if ($m.Success) { return $m.Groups[1].Value } }
    'unknown'
}
function Has-Mod($p) { [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($p)).Contains('UShufflePercentSubsystem') }
function Save-State($s) { $s | ConvertTo-Json | Set-Content $stateFile -Encoding UTF8 }

$restoreLive = $null      # what to put back in Script\ if we fail / only check
$touched = $false         # true once we start changing the game's Script folder
$result = 'FAILED'
try {
    if (Get-Process 'VHOLUME-Win64-Shipping' -ErrorAction SilentlyContinue) { throw 'VHOLUME is running. Close it first.' }
    if (-not (Test-Path "$rel\src")) { throw "No mod source at $rel\src" }
    $buildId = Get-BuildId

    # ---- 1. Which stock cache are we building against? ----------------------------------------
    if (-not (Test-Path $stock) -or -not (Test-Path $stateFile)) {
        # First run: the game's own, unmodded script cache becomes the stock copy we always build against.
        if (Has-Mod $live) { throw 'The game''s script cache is already modded. In Steam: right-click VHOLUME > Properties > Installed Files > Verify integrity of game files, then run this again.' }
        Backup-File $live 'original'
        Copy-Item $live $stock -Force
        Save-State ([pscustomobject]@{ stockSha = (Sha $stock); stockBuildId = $buildId; mergedSha = ''; installedBuildId = '' })
        Write-Host 'Stock script cache saved.'
    }
    $state = Get-Content $stateFile -Raw | ConvertFrom-Json
    $liveSha = Sha $live
    $updated = $false
    if ($liveSha -eq $state.stockSha) {
        if ($state.stockBuildId -ne $buildId) { $state.stockBuildId = $buildId; Save-State $state }
    }
    elseif ($state.mergedSha -and $liveSha -eq $state.mergedSha) {
        # our own merged cache is installed: stock unchanged
    }
    else {
        if (Has-Mod $live) { throw 'The installed script cache is an unrecognised modded file. Run RESTORE.cmd (or Steam > Verify integrity), then try again.' }
        if ($buildId -ne 'unknown' -and $state.stockBuildId -eq $buildId) {
            Backup-File $live 'changed-by-other'
            throw 'The game''s script cache was changed by something else (the game itself has not updated). A backup copy was saved and nothing was touched. If another mod replaces that file, Shuffle% cannot share it - remove that mod or run Steam > Verify integrity, then try again.'
        }
        New-Item -ItemType Directory -Force "$stockDir\old" | Out-Null
        Copy-Item $stock ("$stockDir\old\PrecompiledScript." + $state.stockSha.Substring(0, 8) + '.Cache') -Force
        Copy-Item $live $stock -Force
        Write-Host "GAME UPDATE DETECTED: new stock cache $liveSha (Steam build $buildId, was $($state.stockBuildId))."
        $state.stockSha = $liveSha; $state.stockBuildId = $buildId; $state.mergedSha = ''; $state.installedBuildId = ''
        Save-State $state
        $updated = $true
    }
    $installed = $state.mergedSha -and ((Sha $live) -eq $state.mergedSha)
    Write-Host "Steam build $buildId | stock $($state.stockSha.Substring(0, 8)) | mod installed: $installed | last installed on build: $($state.installedBuildId)"

    if ($Action -eq 'Auto') {
        if ($installed -and $state.installedBuildId -eq $buildId -and -not $updated) { Write-Host 'Up to date - nothing to do.'; $result = 'UP TO DATE'; return }
        Write-Host 'Rebuilding for the current game build...'
        $Action = 'Install'
    }
    if ($Action -eq 'Check') { $restoreLive = "$build\live-before.Cache"; Copy-Item $live $restoreLive -Force }

    # ---- 2. Stage source + stand-ins next to the stock cache ---------------------------------
    $ours = Test-Path "$script\ShufflePercent"       # leftovers of an interrupted run of this installer
    foreach ($f in $stubFiles) {
        if ((Test-Path "$script\$f") -and -not $ours) { throw "Another mod already has Script\$f - not touching it. Remove that file or mod first." }
    }
    $others = @(Get-ChildItem $script -Directory | Where-Object { $n = $_.Name; $n -ne 'ShufflePercent' -and -not ($stubFiles | Where-Object { $_ -like "$n\*" }) })
    if ($others.Count) { Write-Host ('Other script folders found (left untouched): ' + (($others | ForEach-Object Name) -join ', ')) }
    $touched = $true
    Clear-Staged
    Copy-Item "$rel\src" "$script\ShufflePercent" -Recurse
    $ws = "$steamapps\workshop\content\4131730"          # installed workshop maps -> the Other list
    $keys = @(); $names = @()
    if (Test-Path $ws) {
        foreach ($d in (Get-ChildItem $ws -Directory | Sort-Object Name)) {
            $pak = Get-ChildItem $d.FullName -Filter *.pak -File | Select-Object -First 1
            if ($pak) { $keys += "ws_$($d.Name)"; $names += (($pak.BaseName -replace '_[0-9a-fA-F]{8}$', '') -replace '[^\w\- ]', '') }
        }
    }
    $code = "// Generated by Build.ps1 from the Steam workshop folder. Do not edit.`r`n`r`nTArray<FString> SpWorkshopKeys()`r`n{`r`n    TArray<FString> Keys;`r`n"
    foreach ($k in $keys) { $code += "    Keys.Add(`"$k`");`r`n" }
    $code += "    return Keys;`r`n}`r`n`r`nFString SpWorkshopName(FString Key)`r`n{`r`n"
    for ($i = 0; $i -lt $keys.Count; $i++) { $code += "    if (Key == `"$($keys[$i])`")`r`n        return `"$($names[$i])`";`r`n" }
    $code += "    return Key;`r`n}`r`n"
    Set-Content "$script\ShufflePercent\WorkshopMaps.as" $code -Encoding UTF8
    Write-Host "Workshop maps found: $($keys.Count)"
    Copy-Item "$rel\stubs\*" $script -Recurse -Force          # compile-time stand-ins, dropped again by merge.py
    Copy-Item $stock $live -Force
    if (-not (Test-Path "$bin\steam_appid.txt")) { Set-Content "$bin\steam_appid.txt" '4131730' -NoNewline; Set-Content "$stockDir\created-appid.flag" '1' }

    # ---- 3. Compile with the game ------------------------------------------------------------
    Write-Host 'Compiling with the game (it closes itself once the compiled cache is written)...'
    $stockLen = (Get-Item $stock).Length
    # First try quiet (no dialogs, no splash, no sound); if that produces nothing, fall back to the plain windowed launch.
    $attempts = @(
        @('-as-generate-precompiled-data', '-unattended', '-nosplash', '-nosound', '-windowed', '-ResX=960', '-ResY=540'),
        @('-as-generate-precompiled-data', '-windowed', '-ResX=1280', '-ResY=720')
    )
    foreach ($launch in $attempts) {
        $p = Start-Process $exe -ArgumentList $launch -WorkingDirectory $bin -PassThru
        $t0 = Get-Date; $lastSize = -1; $stable = 0
        while (-not $p.HasExited -and ((Get-Date) - $t0).TotalSeconds -lt 240) {
            Start-Sleep -Milliseconds 100
            $len = (Get-Item $live).Length
            if ($len -ne $stockLen -and $len -eq $lastSize) { $stable++ } else { $stable = 0 }
            $lastSize = $len
            # The game itself crashes right after it writes the cache (its own fatal-error window): close it the moment the file is done.
            if ($stable -ge 5) { Write-Host 'Compiled cache written; closing the game.'; break }
        }
        Get-Process 'VHOLUME-Win64-Shipping', 'CrashReportClient' -ErrorAction SilentlyContinue | Stop-Process -Force
        Start-Sleep 1
        if ((Sha $live) -ne $state.stockSha) { break }
        Write-Host 'No cache from this launch; trying the next launch mode...'
    }
    if ((Sha $live) -eq $state.stockSha) { throw ('No cache was generated - this game version is not supported by this Shuffle% yet (compile errors: see the error window or this log). The game is left unmodded. What to do: ' + 'https://bigrypulls.github.io/ShufflePercent/#game-updates') }
    Copy-Item $live "$build\generated.Cache" -Force
    Copy-Item $stock $live -Force

    # ---- 4. Merge + verify ------------------------------------------------------------------
    $py = Find-Python $rel
    Write-Host "Using Python: $py"
    & $py -I "$rel\tools\merge.py" $stock "$build\generated.Cache" "$build\PrecompiledScript.Cache"
    if ($LASTEXITCODE -ne 0) { throw ('Merge/verification failed - the game changed something Shuffle% uses. The game is left unmodded. What to do: ' + 'https://bigrypulls.github.io/ShufflePercent/#game-updates') }

    # ---- 5. Install (or leave the game untouched for Check) ----------------------------------
    Clear-Staged
    if ($Action -eq 'Install') {
        Copy-Item "$build\PrecompiledScript.Cache" $live -Force
        $state.mergedSha = Sha $live; $state.installedBuildId = $buildId; Save-State $state
        $result = 'INSTALLED'
        Write-Host "`nInstalled for Steam build $buildId. Launch VHOLUME normally. RESTORE.cmd puts the stock game back."
    }
    else {
        Copy-Item $restoreLive $live -Force
        $result = 'CHECK PASSED'
        Write-Host "`nCheck passed for Steam build ${buildId}: the mod compiles and merges. Nothing was installed."
    }
}
catch {
    Write-Host "FAILED: $_"
    # Never leave the game half-modded: put back what was there (Check) or the vanilla cache (Install).
    try {
        if (-not $touched) { return }
        Clear-Staged
        if ($restoreLive -and (Test-Path $restoreLive)) { Copy-Item $restoreLive $live -Force }
        elseif (Test-Path $stock) { Copy-Item $stock $live -Force }
    } catch { }
}
finally {
    Add-Content "$build\last-result.txt" ("{0}  {1}  {2}" -f (Get-Date -Format 's'), $result, $Action)
    Stop-Transcript | Out-Null
    if ($StartGame -and ($result -eq 'INSTALLED' -or $result -eq 'UP TO DATE')) {
        # The compile step's game (and its crash reporter) must be fully gone, or Steam ignores the launch.
        for ($i = 0; $i -lt 50 -and (Get-Process 'VHOLUME-Win64-Shipping', 'CrashReportClient' -ErrorAction SilentlyContinue); $i++) { Start-Sleep -Milliseconds 200 }
        Start-Sleep 2
        Write-Host 'Starting VHOLUME through Steam...'
        Start-Process 'steam://rungameid/4131730'
        for ($i = 0; $i -lt 40 -and -not (Get-Process 'VHOLUME-Win64-Shipping' -ErrorAction SilentlyContinue); $i++) { Start-Sleep -Milliseconds 500 }
        if (-not (Get-Process 'VHOLUME-Win64-Shipping' -ErrorAction SilentlyContinue)) {
            Write-Host 'Steam did not start it; starting the game directly...'
            Start-Process $exe -WorkingDirectory $bin
        }
    }
}
