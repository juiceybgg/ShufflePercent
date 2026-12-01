# Shuffle% changelog

## 1.0.1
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
