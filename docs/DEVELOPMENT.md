# Development and improvements

Donkey Kong Arcade PC-Port by edremix

This document describes the work completed across the project and separates the public ROM-free Windows edition from earlier private builds.

## Independent game implementation

The game was implemented in Godot for Windows and Android. It runs its own movement, collision, enemy, score, life, stage-transition and audio logic. No arcade CPU emulator, libretro core or ROM-code interpreter is included. Static data conversion is used to read graphics, palettes, layout tables and music from a user-supplied supported ROM.

## Gameplay and level design

- Implemented barrels, conveyors, elevators and rivets, including hazards, ladders, items and hammers.
- Corrected sprite assembly, mirroring and palette selection for characters, enemies and items.
- Rebuilt the conveyor, elevator and rivet platform/ladder layouts using the static coordinate tables and visual reference; retained the user-approved barrel-stage geometry.
- Added inward conveyor movement toward the central oil drum, stage-specific conveyor behavior and retracting ladders.
- Reworked elevator movement, small jump platforms, spring hazards, and lethal/crushing conditions.
- Added all eight rivets, individual gaps, collection while moving/jumping and enemy behavior around gaps.
- Corrected ladder exits so horizontal and slightly diagonal controller input can leave the upper/lower ends without immediately grabbing another ladder. Mid-ladder sideways teleporting remains blocked.
- Added the US stage sequence. Repeated barrel screens are intentional progression, not a restart.

## Controls and accessibility

- Keyboard, mouse/touch and Bluetooth/USB gamepad support.
- D-pad and analog-stick movement, jump, start/pause and controller-operated menus.
- Per-controller mapping with a guided calibration sequence, saved between runs.
- Device-independent controller handling, connection/reconnection support and automatic pause when the active controller disconnects.
- German/English UI selection covering menus, pause prompts, save messages and controller setup. The language preference is stored separately from game-state saves.

## Music and effects

- Converted finite melody/note and wavetable data into WAV music, without executing the original sound CPU program.
- Added stage, intro, intermission, hammer, warning, point, death and clear/rescue music as applicable.
- Separated music, effect and movement-sound playback so effects do not repeatedly interrupt the stage music.
- Earlier private builds used a separately sourced historical walking recording. The public ROM-free edition replaces it with an original synthesized walking sound and distributes no historical recording.

## Picture formats and graphics

- Windows: Original, 4:3, 16:9, 21:9 and 32:9. The complete playfield retains its proportions; extra width is used for decorative panels.
- Classic rendering preserves the pixel look. Optional HD applies contour smoothing at four times texture resolution plus edge shading and platform accents. It is an enhancement of the existing graphics, not newly drawn HD characters.
- Picture options persist between sessions.
- Icons were revised during development. The public release uses a neutral, independently drawn arcade-cabinet icon rather than ROM-derived character artwork.

## Rewind and save states

- Up to 20 seconds of rewind, including movement, hazards, death and stage transitions.
- Three persistent save slots with keyboard, gamepad and touch access.
- State capture includes world arrays, player and ladder/jump state, lifts, rivets, enemies, timers, scores/lives, RNG state and music position.
- Checksums and format validation reject damaged, empty or incompatible saves. Loading pauses before gameplay resumes.
- Rewind branching and deterministic replay were tested. User preferences and controller mappings remain independent of restored gameplay states.

## Android work

Earlier private Android builds include touch controls, gamepad handling, Original/Fullscreen options and automatic touch/gamepad visibility. Landscape was tried and removed at the user's request; Android remains portrait-only. The user confirmed gamepad operation and completed baseline device/playthrough checks.

**No Android APK is published in the ROM-free GitHub release:** the existing APK contains pre-extracted game data. A separately designed user-ROM import flow would be required before publishing an Android binary without that data.

## Installers, documentation and release work

- Created native English Windows setup and uninstall flows with Start menu/optional desktop shortcuts, install-folder selection and user-data preservation.
- The private release had both bundled-ROM and user-supplied-ROM installers. Only the latter is published on GitHub.
- The public installer validates the supported archive by chip name, size and SHA-256, then generates gameplay graphics, palettes, layouts and music offline. It integrates the user's own ROM locally and removes temporary converter/chip files afterward.
- Translated the documentation to English, added separate installation/setup guides and the credit shown above.
- Consolidated release downloads, known limitations, source and SHA-256 checksums.
- Published a clean GitHub history containing ROM-free source and a ROM-free Windows installer. Existing ROM-bundled installers, pre-extracted runtime assets, Android APKs, signing keys and old all-in-one archives were not uploaded.
- Added a source/executable-pack audit script and export exclusions to help prevent accidental inclusion of generated data.

## Verification and practical limits

Automated checks cover movement/jumps, ladders, controls, layout data, lift direction, walking-sound triggers, UI language persistence, save-slot validation, corrupt-state rejection, RNG replay and rewind. Imported static assets were compared byte-for-byte against the prepared release output. The public supplied-ROM installer and its installed game passed their tests. Baseline normal Windows installation/update/uninstall, Android and longer gameplay checks were reported as completed by the user.

This remains an independent approximation: exact arcade timing, original enemy AI, all cutscenes, monitor color reproduction and some analog sound behavior are not fully reconstructed. Windows packages are unsigned. The public importer supports the documented US ROM set, not every ROM revision.

## Screenshots

See the [screenshot gallery](SCREENSHOTS.md) for four stage types, HD widescreen and the English language/settings menu. These are actual game captures made after a local ROM import; they are documentation images, not ROM archives or reusable runtime asset packs.
