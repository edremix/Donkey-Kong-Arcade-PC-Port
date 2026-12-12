# RecompLauncher support (1.1.0)

Donkey Kong Arcade PC-Port by edremix

## Play

Use the Windows x64 portable ZIP, not the legacy setup executable. Extract it and open DonkeyKong.exe. Choose your supported US dkong.zip when asked. It is checked against installer/rom-manifest.json: all required chip lengths and SHA-256 hashes must match. Conversion is local and offline. No ROM or extracted runtime game data is shipped.

In RecompLauncher, enable Developer tools, use **Add a build**, and select the extracted folder containing DonkeyKong.exe and recomplauncher.json. Check the Developer tab, run Easy Setup with your archive, then Play. Once the project is listed, use its catalog release instead.

The manifest exposes aspect ratio, Classic/HD graphics and language using the existing display.cfg INI keys. Saves, settings, logs and cache have folder actions. Gamepad Select opens the settings menu; the launcher mode adds Quit. Big Picture requests fullscreen. Background controller input is suppressed in launcher mode.

## Data and updates

RECOMPLAUNCHER_DATA takes precedence over --data=ABSOLUTE_DIRECTORY. All managed writes are below that directory:

| Path | Contents |
| --- | --- |
| game/dkong.zip | Validated copy supplied by the player, retained for update rebuilds |
| game/assets | Locally converted graphics, layouts and audio |
| game/prepare.done | Converter fingerprint and source/output checksums, committed last |
| user/states | Existing three save slots, unchanged format |
| user/scores.cfg | Scores |
| user/controllers.cfg | Controller profiles |
| user/display.cfg | Display and language settings |
| logs | Preparation and engine logs |
| cache | Engine-only userdata/cache, temporary preparation files and lock |

**Changelog:** RecompLauncher data now uses its supplied data directory. Existing standalone user data stays in its original location and is not copied automatically. Use the launcher's save backup/restore for managed saves.

Without the new data option/environment, existing standalone installations still use adjacent assets and `%APPDATA%/Godot/app_userdata/Donkey Kong – Neuimplementierung`. A fresh portable standalone install imports its copy into game/assets below that ordinary per-user directory. No system environment variable is changed: only the engine child's environment is redirected in managed mode. There is no self-updater, downloader, registry modification or privilege elevation in the portable entry point or preparation step.

Preparation uses the same shipped DonkeyKong.exe with --prepare, --game=ARCHIVE and --data=DIRECTORY. It prints UTF-8 progress lines, returns 12 for missing input, 13 for bad input (both with wrong-input game), and 14 for other failures. A current checksum-verified build prints `progress 1 Already built`. The importer fingerprint includes its source and ROM manifest. An update can rebuild from the retained archive with --game omitted. OS file locks release on termination; the next run removes abandoned work and recovers an interrupted asset swap. No game executable is compiled or generated during setup.

## Build and validate

1. Run scripts/Build-Game.ps1 with Godot 4.5.1 and its Windows release template.
2. Run scripts/Build-Portable.ps1 with -NodeRuntime and -NodeLicense (the complete license for that exact Node binary). Node 24 requires Windows 10 or later. No ROM is used in either build.
3. Install developer dependencies (`npm install`), download the official schema from https://recomplauncher.com/schema/recomplauncher.json, and run `npm run validate:launcher -- PATH_TO_SCHEMA`.
4. Release only the generated DonkeyKong-vVERSION-Windows-x64.zip. Its root contains DonkeyKong.exe and recomplauncher.json; runtime/ contains the shipped Godot runtime and tools/ the offline importer/runtime. Never package recompdata, user data or locally imported assets. Tag releases and attach this ZIP to the GitHub release. The old setup EXE does not support launcher installation.

The bundled runtime and converter are fixed shipped programs, not a builder that replaces the entry point. Legacy installer code reuses the same ROM validator but is not compiled into the portable program.

## Verification and limits

Only Windows x64 is shipped here. No Linux, macOS or Android program is advertised. Every manifest write path resolves below {data}; there are no Linux usr/ or AppImage paths. Proton and Steam Deck are untested; a native Linux build would need its own entry point and path testing.

No archive-level dumps CRC/size values are claimed: those values were not verified against an authoritative database, and ZIP containers vary. Chip SHA-256 checking remains the project's existing validation. RecompLauncher itself may therefore not show its verified-copy badge. There is no RetroAchievements integration, no mod folder and no invented setting for either.

A full RecompLauncher UI run, physical gamepad focus/quit behavior and other operating systems require manual testing. Potential follow-ups: native Linux/macOS packaging (large); SDL controller backend integration (medium/large; current Godot mapping remains); commented complete default settings (small); bounded multi-run log rotation (small).

Version 1.1.0 adds the official SDK and an original draft achievement set; see ACHIEVEMENTS.md. Public account functionality is pending catalog assignment and team approval.
