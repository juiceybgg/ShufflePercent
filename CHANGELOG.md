# Shuffle% changelog

## 1.2.1 (2026-12-21)

No change to how Shuffle% plays.

- Installer: if the record of what is installed goes missing, the installer now recognises every one of my mods in the game file, so it can no longer save an already modded file as the original. It also knows the original file of the current VHOLUME version (Steam build 27527208).

## 1.2.0 (2026-12-17)

- Shuffle% now opens from the Mods button on the main menu, with Run history next to it. The button is shared with other VHOLUME mods and shows up when an installed mod has a menu page. Shuffle% can be switched off there without uninstalling it.
- Workshop maps that are no longer available are skipped instead of freezing the run, and the F8 panel says which one was skipped.
- B-side detection now keeps the full built-in list and only adds levels the game reports on top of it.

## 1.1.2

- Download re-uploaded: INSTALL.cmd now says which version you are installing, which you have and which is newest, and can fetch the newest one for you.
No change to how Shuffle% plays. Installer update:
- Works with the 2026-12-07 VHOLUME update.
- Installs alongside our other VHOLUME mods: each install adds to the others.
- Updating from 1.0.x after a game update: just run the new INSTALL.cmd. Do not run the old RESTORE.cmd.
- The installer no longer mistakes a game file changed by another mod (for example InfiniRace) for the original. It now tells you, and lets you keep that file and continue from the original game file, or cancel ([#1](https://github.com/juiceybgg/ShufflePercent/issues/1)).

## 1.0.3
- Playlists only hold levels from the pool you are looking at. Switching between MAIN / B-SIDES / ALL / OTHER drops
  picks from categories that are no longer shown, so a B-side picked in the B-SIDES view is #1, not #33 behind hidden
  main levels.
- Loading a playlist opens a view that shows all of its levels (MAIN, B-SIDES, OTHER, or ALL if it is mixed).

## 1.0.2
- Level changes no longer leave the game's leaderboard on screen in the next map, and Shuffle% never hides the
  leaderboard or changes input any more (fixes Tab locking movement).
  - Normal levels: after a finish, Shuffle% waits until the game has opened its own end-of-level leaderboard, then
    switches (the leaderboard needs the online result, so this takes a few seconds; switching earlier made it open
    in the next map). If none appears within 8 s (e.g. offline) it switches anyway.
  - Racetrack: the finish line is next to the start, so the game is still "finished" until the next lap starts.
    Shuffle% now does the game's own new-lap reset first, then switches about half a second after the finish.
- INSTALL.cmd starts VHOLUME when it is done.
- The page and README say which VHOLUME build each Shuffle% version is for, and what to do after a game update.
- Installer: merge no longer stops on a coincidental byte match ("func id ... outside class record").

## 1.0.1 (superseded by 1.0.2)
- Level change waits 3 s after a finish (was 1.5 s), so the game's end-of-level leaderboard is fully up and closes with the map change instead of carrying over.
- Leftover-leaderboard safety net now only runs in the first 5 s after a level loads, once, and never after Tab: opening the leaderboard yourself no longer locks movement.

## 1.0.0
- First public package (dev\PACKAGE.cmd builds ..\ShufflePercent-Public\ShufflePercent-<version>.zip).
- Game and Python are found automatically; first run adopts the game's own script cache as the stock copy.
- Racetrack / Credits00 are the first / last rows of the main list; hidden for B-sides / Other only runs.
- Level ticking uses the game's button events (reliable click and drag-select).

## 0.3.0
- Modes: SHUFFLE%, CHALLENGE (5 levels, target = best + margin), PLAYLIST (named, ordered, never paused; A.A.T preset).
- Racetrack / Credits are real list entries (random pool) plus optional first/last pins.
- Drag-select levels (playlist order = drag order). All windows draggable (keeps centre on tab change), close button, wheel scroll.
- Run history: recent runs, vs best / target, personal bests, per-run splits.
- Input hygiene: nothing is read while a Shuffle% window is closed except F8 in a run.
- Update tooling: UPDATE.cmd / CHECK_UPDATE.cmd detect a new game build, adopt the new vanilla cache, rebuild or report what broke.
- Repo cleanup: single release folder, Routebook/diagnostics removed.

## 0.2.0
- Setup screen, F8 splits, exact bests from the game's ghost data, workshop maps.
