# Shuffle%

A VHOLUME mod for random runs, challenges and playlists.

**[Download 1.1.2](https://github.com/juiceybgg/ShufflePercent/releases/download/v1.1.2/ShufflePercent-1.1.2-standalone.zip)**

For VHOLUME Steam build <!-- build -->27325765<!-- /build --> (<!-- date -->2026-12-11<!-- /date -->), Windows. [Changelog](CHANGELOG.md). [Older versions](https://github.com/juiceybgg/ShufflePercent/releases)

![Shuffle% menu](media/menu.jpg)

## Modes

- Shuffle%: a random run through the levels you pick.
- Challenge: 5 levels you have times on, each with a target. Beat the total.
- Playlist: your own lists in your own order. Has an All Author Times preset.

Every run is saved with splits. Press F8 during a run to see them.

## Install

Want this together with my other mods? Use the [VHOLUME Mod Loader](https://github.com/juiceybgg/VHOLUME-Mod-Loader): it installs, updates and removes them for you.

1. Unzip it somewhere like your Desktop (not the game folder).
2. Close VHOLUME and run `INSTALL.cmd`.
3. The game starts when it's done. SHUFFLE% is in the main menu.

To uninstall, run `RESTORE.cmd`.

Updating from an older version: just run `INSTALL.cmd` from the new download. Do not run the old version's `RESTORE.cmd` after a game update: 1.0.3 and older would put the previous game's script file back. If you already did, use Steam's Verify integrity of game files, then install.

## Game updated?

Run `UPDATE.cmd`. If that doesn't fix it, check [releases](https://github.com/juiceybgg/ShufflePercent/releases) for a new version.

<details>
<summary>No new version yet? Go back to the matching game version</summary>

1. Press Win+R, enter `steam://open/console`.
2. Run the command for your Shuffle% version from the table and wait for *Depot download complete*. The download lands in `steamapps\content\app_4131730\depot_4131731` inside your Steam folder.
3. Copy the downloaded files over your VHOLUME folder, then run `INSTALL.cmd`.

Steam can update the game again later. Verify integrity of game files gets you back to the latest version.

<!-- versions -->
| Shuffle% | VHOLUME Steam build | Game updated | Steam console command for that game version |
|---|---|---|---|
| [1.1.2](https://github.com/juiceybgg/ShufflePercent/releases/tag/v1.1.2) | 27325765 | 2026-12-11 | `download_depot 4131730 4131731 5022810199269099972` |
| [1.0.3](https://github.com/juiceybgg/ShufflePercent/releases/tag/v1.0.3) | 26877153 | 2026-11-25 | `download_depot 4131730 4131731 3802526547632874139` |
| [1.0.2](https://github.com/juiceybgg/ShufflePercent/releases/tag/v1.0.2) | 26877153 | 2026-11-25 | `download_depot 4131730 4131731 3802526547632874139` |
| [1.0.1](https://github.com/juiceybgg/ShufflePercent/releases/tag/v1.0.1) | 26877153 | 2026-11-25 | `download_depot 4131730 4131731 3802526547632874139` |

<!-- /versions -->

</details>

## Notes

Shuffle% just loads levels for you. They play exactly like normal and your level times and PBs count. Full runs have their own timer.

Unofficial, not affiliated with the VHOLUME devs.
