SHUFFLE%  -  an extra game mode for VHOLUME
==========================================

WHAT IT ADDS
  A SHUFFLE% button in the main menu with three modes:
    SHUFFLE%   a random run of the levels you tick (Main / B-sides / All / Other + Workshop). Choose the length.
               Main runs can start on racetrack and end on Credits00 (tick the two boxes), or leave them in the shuffle.
    CHALLENGE  5 random levels you already have a time on. Each gets a target (your best + a margin: Chill / Normal / Hard).
               Beat the total.
    PLAYLIST   your own named, ordered lists (click or drag levels in the order you want). The A.A.T PRESET button
               builds All Author Times: racetrack, every main level, every B-side, credits. Playlist runs never pause.
  RUN HISTORY  recent runs, mode, time, +/- versus your best or target, personal bests, and splits for every run.
  In a run, F8 opens the splits panel (it pauses the game and timer, except in PLAYLIST runs). Windows can be dragged,
  [ X ] closes, the mouse wheel scrolls. Nothing else is read while a Shuffle% window is closed.

INSTALL
  1. Python 3 is needed for one install step. If it is missing, INSTALL.cmd asks whether to download a portable copy
     (about 10 MB, from python.org, kept inside this folder) - or say N and install Python yourself from python.org
     (tick "Add python.exe to PATH"). Want nothing to install at all? Use the -standalone zip instead.
  2. Extract this whole folder somewhere ordinary (Documents, Desktop...). Not inside the game folder or Program Files.
  3. Close VHOLUME. Double-click INSTALL.cmd. It finds the game through Steam by itself; if it can't, it asks you to
     paste the VHOLUME folder (or the .exe) path, or browse to it, and remembers it.
     It builds Shuffle% with the game's own compiler: a game window opens and closes by itself, it takes a minute or two.
     When it says "Installed", start the game normally.

AFTER A GAME UPDATE
  Steam may replace the game's script file, which switches the mod off. Double-click UPDATE.cmd: it notices the new
  game version, rebuilds Shuffle% against it, and tells you plainly if something no longer fits (the game is then left
  unmodded).

REMOVE
  Double-click RESTORE.cmd. The game goes back to its original script file. Your Shuffle% saves (settings, playlists,
  run history) are kept in the game's normal save folder and are not deleted.

GOOD TO KNOW
  - It only touches what it adds: Script\ShufflePercent and the game's one compiled script file. Other mods' files are never
    moved or deleted, and before anything of someone else's could be replaced a copy is saved to core\backup.
  - Shuffle% only reads game timing and your saved bests. It does not write times, ghosts or leaderboard entries.
  - It does change the game's script file, though. If you play online or care about leaderboard eligibility, run
    RESTORE.cmd first. You use it at your own risk; it is an unofficial fan mod.
  - If something goes wrong, core\build\build-log.txt has the full log. In Steam, "Verify integrity of game files"
    always puts the game back to normal.
  - Wrong game folder picked up? Delete core\game-path.txt and run INSTALL.cmd again.
