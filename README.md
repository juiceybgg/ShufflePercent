# Shuffle%

An extra game mode for [VHOLUME](https://store.steampowered.com/app/4131730/): random runs of the levels you pick,
challenges against your own bests, and your own ordered playlists, with run history and splits.

**[Download version 1.0.1](https://github.com/BigRyPulls/ShufflePercent/releases/download/v1.0.1/ShufflePercent-1.0.1-standalone.zip)**
· [All releases](https://github.com/BigRyPulls/ShufflePercent/releases) · [Website](https://bigrypulls.github.io/ShufflePercent/) · [Changelog](CHANGELOG.md)

## Install
1. Download the zip and extract the whole folder somewhere ordinary (Documents, Desktop). Not inside the game folder.
2. Close VHOLUME and double-click `INSTALL.cmd`. A game window opens and closes by itself while it builds; it takes a minute or two.
3. When it says *Installed*, start the game normally. The SHUFFLE% button is in the main menu.

After a game update, run `UPDATE.cmd`. To remove it, run `RESTORE.cmd` (your Shuffle% saves are kept).
Steam's *Verify integrity of game files* always puts the game back to normal.

## Good to know
- It only reads game timing and your saved bests. It never writes times, ghosts or leaderboard entries.
- It does change the game's compiled script file. Run `RESTORE.cmd` before playing online if you care about that.
- Unofficial fan mod, not affiliated with the VHOLUME developers. Use at your own risk.

## What's in this repo
`src/` the mod (AngelScript), `stubs/` compile-time stand-ins for the game classes it reads,
`scripts/` the installer (PowerShell), `tools/` the cache merger (Python). No game files are included:
the installer compiles the mod with your own copy of the game.
