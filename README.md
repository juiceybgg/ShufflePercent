# Shuffle%

An extra game mode for [VHOLUME](https://store.steampowered.com/app/4131730/): random runs of the levels you pick,
challenges against your own bests, and your own ordered playlists, with run history and splits.

**[Download version 1.0.2](https://github.com/BigRyPulls/ShufflePercent/releases/download/v1.0.2/ShufflePercent-1.0.2-standalone.zip)**
· [All releases](https://github.com/BigRyPulls/ShufflePercent/releases) · [Website](https://bigrypulls.github.io/ShufflePercent/) · [Changelog](CHANGELOG.md)

Works with VHOLUME Steam build <!-- build -->26877153<!-- /build --> (<!-- date -->2026-11-25<!-- /date -->), Windows.

## Install
1. Download the zip and extract the whole folder somewhere ordinary (Documents, Desktop). Not inside the game folder.
2. Close VHOLUME and double-click `INSTALL.cmd`. A game window opens and closes by itself while it builds; it takes a minute or two.
3. When it says *Installed*, VHOLUME starts by itself. The SHUFFLE% button is in the main menu.

## When VHOLUME updates
A game update switches Shuffle% off until it is rebuilt. In order:
1. **Run `UPDATE.cmd`.** It rebuilds Shuffle% for the new game version. Most updates are fine; if something no longer fits it says so and leaves the game unmodded.
2. **Check for a newer Shuffle%** on the [releases page](https://github.com/BigRyPulls/ShufflePercent/releases).
3. **Still nothing and you really want to play?** Put VHOLUME back on the game version your Shuffle% was made for:
   1. Open the Steam console: paste `steam://open/console` into the Windows Run box (Win+R) or a browser.
   2. Type the command for your Shuffle% version from the table below and wait for *Depot download complete*.
   3. Copy everything from the folder it names (`...\steamapps\content\app_4131730\depot_4131731`) over your VHOLUME game folder, then run `INSTALL.cmd`.

Steam may update the game again later; repeat the copy if so. An older game version may not be able to join players on the newest one. Steam's *Verify integrity of game files* takes you back to the latest version.

<!-- versions -->
| Shuffle% | VHOLUME Steam build | Game updated | Steam console command for that game version |
|---|---|---|---|
| 1.0.2 | 26877153 | 2026-11-25 | `download_depot 4131730 4131731 3802526547632874139` |
| 1.0.1 | 26877153 | 2026-11-25 | `download_depot 4131730 4131731 3802526547632874139` |
| 1.0.0 | 26877153 | 2026-11-25 | `download_depot 4131730 4131731 3802526547632874139` |

<!-- /versions -->

## Remove
Run `RESTORE.cmd` (your Shuffle% saves are kept). Steam's *Verify integrity of game files* always puts the game back to normal.

## Good to know
- It's essentially a glorified level loader: it picks the levels and loads them one after another, and the game plays each one exactly as normal, so your individual level times are recorded as usual.
- A full Shuffle% run has its own separate timer, kept by the mod. It does not touch the game's full-run times.
- It does change the game's compiled script file. Run `RESTORE.cmd` before playing online if you care about that.
- Unofficial fan mod, not affiliated with the VHOLUME developers. Use at your own risk.

## What's in this repo
`src/` the mod (AngelScript), `stubs/` compile-time stand-ins for the game classes it reads,
`scripts/` the installer (PowerShell), `tools/` the cache merger (Python). No game files are included:
the installer compiles the mod with your own copy of the game.
