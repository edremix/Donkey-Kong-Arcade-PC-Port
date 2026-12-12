# Public ROM-free edition 1.0.3

Donkey Kong Arcade PC-Port by edremix

- Added RecompLauncher Easy Setup, display/language options, save backups and folder actions.
- Added a portable Windows x64 ZIP containing recomplauncher.json next to the stable game entry point. The legacy installer is not used by RecompLauncher.
- ROM conversion remains offline, reuses chip SHA-256 validation and supports update rebuilds from the player's retained copy.
- Preparation reports progress, rejects wrong input clearly, verifies prepared output checksums and recovers abandoned work.
- RecompLauncher data now uses the supplied data directory. Existing standalone user data stays in place and is not copied automatically; use launcher save backup/restore for managed saves.
- Launcher mode requests fullscreen in Big Picture, adds a controller-accessible Quit menu option and ignores background controller input.
- Gameplay, graphics and save/config formats are unchanged. No updater or first-start download is added.
- Only ROM-free Windows builds are distributed. Linux, macOS, Proton, Steam Deck, Android and the full RecompLauncher UI were not tested for this integration.

## Previous version: 1.0.2

- ROM-free Windows installer; neutral arcade icon and procedural walking sound.
- German/English UI and save compatibility retained.
- Android and all-in-one/with-ROM releases excluded from public distribution.
